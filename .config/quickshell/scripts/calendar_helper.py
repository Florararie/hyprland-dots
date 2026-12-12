#!/usr/bin/env python3
"""Calendar data helper for the Quickshell clock panel.

Subcommands print a single JSON object on stdout so the QML side never has to
parse human-readable output:

  countries                     supported holiday regions, with names
  holidays --country US --year 2026 [--year ...]
  events                        all saved custom events
  add --date 2026-12-24 --title "..." [--time HH:MM] [--notes "..."] [--repeat]
  delete --id <event id>

Custom events live in $XDG_DATA_HOME/quickshell/calendar-events.json
(~/.local/share/quickshell/... when XDG_DATA_HOME is unset).
"""

import argparse
import json
import os
import sys
import tempfile
import uuid
from datetime import date, datetime

try:
    import holidays as holidays_lib
except ImportError:  # reported through JSON instead of a traceback
    holidays_lib = None


ISO_COUNTRIES = "/usr/share/iso-codes/json/iso_3166-1.json"


def data_path():
    base = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    return os.path.join(base, "quickshell", "calendar-events.json")


def emit(payload):
    json.dump(payload, sys.stdout, ensure_ascii=False, separators=(",", ":"))
    sys.stdout.write("\n")


def fail(message):
    emit({"error": message})
    sys.exit(0)


def load_events():
    path = data_path()
    if not os.path.exists(path):
        return []
    try:
        with open(path, "r", encoding="utf-8") as handle:
            payload = json.load(handle)
    except (OSError, ValueError):
        return []
    events = payload.get("events") if isinstance(payload, dict) else payload
    return events if isinstance(events, list) else []


def save_events(events):
    path = data_path()
    directory = os.path.dirname(path)
    os.makedirs(directory, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=".calendar-", dir=directory)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump({"version": 1, "events": events}, handle, ensure_ascii=False, indent=2)
            handle.write("\n")
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def country_names():
    try:
        with open(ISO_COUNTRIES, "r", encoding="utf-8") as handle:
            return {entry["alpha_2"]: entry["name"] for entry in json.load(handle)["3166-1"]}
    except (OSError, ValueError, KeyError):
        return {}


def supported_countries():
    if holidays_lib is None:
        return set()
    return {code for code in holidays_lib.list_supported_countries() if len(code) == 2}


def cmd_countries(_args):
    if holidays_lib is None:
        fail("python-holidays is not installed")
    names = country_names()
    codes = supported_countries()
    options = [{"value": code, "label": names.get(code, code)} for code in codes]
    options.sort(key=lambda item: item["label"].casefold())
    emit({"countries": options})


def cmd_holidays(args):
    if holidays_lib is None:
        fail("python-holidays is not installed")

    country = (args.country or "US").upper()
    if country not in supported_countries():
        fail("Unsupported holiday region: " + country)

    years = args.year or [date.today().year]
    try:
        # Each country supports a different set of categories. Passing all of
        # them includes observances such as Halloween and Valentine's Day that
        # the default public-only set leaves out.
        country_class = holidays_lib.country_holidays(country)
        categories = tuple(getattr(country_class, "supported_categories", ()) or ())
        if categories:
            calendar = holidays_lib.country_holidays(
                country, years=years, categories=categories)
        else:
            calendar = holidays_lib.country_holidays(country, years=years)
    except Exception as error:  # python-holidays raises several types here
        fail("Could not load holidays: " + str(error))

    entries = []
    for day in sorted(calendar.keys()):
        name = calendar.get(day)
        if isinstance(name, (list, tuple)):
            name = ", ".join(str(part) for part in name)
        entries.append({"date": day.isoformat(), "name": str(name)})

    emit({"country": country, "years": years, "entries": entries})


def cmd_events(_args):
    emit({"events": load_events()})


def cmd_add(args):
    try:
        parsed = datetime.strptime(args.date, "%Y-%m-%d").date()
    except ValueError:
        fail("Date must be YYYY-MM-DD")

    title = " ".join((args.title or "").split())
    if title == "":
        fail("Event title cannot be empty")
    if len(title) > 120:
        fail("Event title is too long")

    time = (args.time or "").strip()
    if time != "":
        try:
            datetime.strptime(time, "%H:%M")
        except ValueError:
            fail("Time must be HH:MM")

    notes = (args.notes or "").strip()
    if len(notes) > 1000:
        fail("Event notes are too long")

    event = {
        "id": uuid.uuid4().hex[:12],
        "date": parsed.isoformat(),
        "title": title,
        "time": time,
        "notes": notes,
        "repeat": bool(args.repeat),
    }
    events = load_events()
    events.append(event)
    events.sort(key=lambda item: (item.get("date", ""), item.get("time", ""), item.get("title", "")))
    save_events(events)
    emit({"ok": True, "event": event})


def cmd_delete(args):
    events = load_events()
    remaining = [event for event in events if event.get("id") != args.id]
    if len(remaining) == len(events):
        fail("Event not found")
    save_events(remaining)
    emit({"ok": True, "id": args.id})


def main():
    parser = argparse.ArgumentParser(description="Calendar helper for Quickshell")
    subparsers = parser.add_subparsers(dest="command", required=True)

    subparsers.add_parser("countries").set_defaults(handler=cmd_countries)

    holidays_parser = subparsers.add_parser("holidays")
    holidays_parser.add_argument("--country", default="US")
    holidays_parser.add_argument("--year", action="append", type=int)
    holidays_parser.set_defaults(handler=cmd_holidays)

    subparsers.add_parser("events").set_defaults(handler=cmd_events)

    add_parser = subparsers.add_parser("add")
    add_parser.add_argument("--date", required=True)
    add_parser.add_argument("--title", required=True)
    add_parser.add_argument("--time", default="")
    add_parser.add_argument("--notes", default="")
    add_parser.add_argument("--repeat", action="store_true")
    add_parser.set_defaults(handler=cmd_add)

    delete_parser = subparsers.add_parser("delete")
    delete_parser.add_argument("--id", required=True)
    delete_parser.set_defaults(handler=cmd_delete)

    args = parser.parse_args()
    args.handler(args)


if __name__ == "__main__":
    main()
