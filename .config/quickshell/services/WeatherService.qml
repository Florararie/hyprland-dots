import QtQuick
import Quickshell
import Quickshell.Io
import "../core/WeatherProviders.js" as WeatherProviders

// Weather for the bar. Open-Meteo is the default because it needs no account
// or API key; WeatherAPI.com and OpenWeatherMap are available for people who
// already have a key. Every provider is normalised to the same small shape:
//
//   current: { temp, feels, kind, description, humidity, wind, isDay }
//   days:    [{ label, kind, min, max }]
//
// Requests go through curl rather than a QML HTTP client so the shell keeps
// working with the network tools already present on an Arch install.
Item {
    id: root

    property SettingsStore settings
    property SecretsStore secrets

    property string status: "idle"      // idle | unset | loading | ok | error
    property string errorText: ""
    property string location: ""
    property var current: null
    property var days: []
    property string lastUpdated: ""

    readonly property string provider: settings ? settings.weatherProvider : "open-meteo"
    readonly property string city: settings ? String(settings.weatherCity).trim() : ""
    readonly property string apiKey: secrets ? secrets.weatherApiKey : ""
    readonly property string units: settings ? settings.weatherUnits : "fahrenheit"
    readonly property int refreshMinutes: settings ? settings.weatherRefreshMinutes : 15

    readonly property bool configured: city !== ""
    readonly property bool needsKey: provider !== "open-meteo" && apiKey === ""
    readonly property bool ready: status === "ok" && current !== null
    readonly property string tempText: root.ready
            ? Math.round(root.current.temp) + (root.units === "fahrenheit" ? "°F" : "°C")
            : (root.status === "loading" ? "…" : "--")

    property real latitude: 0
    property real longitude: 0
    property string geocodedCity: ""

    property bool geoBusy: false
    property bool weatherBusy: false

    // Glyphs come from the Weather Icons set bundled with every Nerd Font
    // (U+E300..E3C7). The Font Awesome lookalikes (f6c4, f75f, f73d, f740,
    // f72e) are not in the Nerd Font build and painted tofu boxes.
    readonly property string humidityIcon: "\ue373"
    readonly property string windIcon: "\ue34b"

    function iconFor(kind, isDay) {
        return WeatherProviders.iconFor(kind, isDay);
    }

    function labelFor(kind) {
        return WeatherProviders.labelFor(kind);
    }

    function kindFromWmo(code, isDay) {
        return WeatherProviders.kindFromWmo(code, isDay);
    }

    function kindFromWeatherApi(code, isDay) {
        return WeatherProviders.kindFromWeatherApi(code, isDay);
    }

    function kindFromOwm(id, isDay) {
        return WeatherProviders.kindFromOwm(id, isDay);
    }

    function dayLabel(offset) {
        return WeatherProviders.dayLabel(offset);
    }

    function fail(message) {
        root.status = "error";
        root.errorText = message;
        root.geoBusy = false;
        root.weatherBusy = false;
    }

    function refresh() {
        if (!root.configured) {
            root.status = "unset";
            root.current = null;
            root.days = [];
            return;
        }
        if (root.needsKey) {
            root.status = "error";
            root.errorText = "API key required for " + root.provider;
            return;
        }
        if (root.geoBusy || root.weatherBusy)
            return;

        root.status = "loading";
        root.errorText = "";

        if (root.geocodedCity === root.city && root.latitude !== 0) {
            root.requestWeather();
            return;
        }

        root.geoBusy = true;
        geoProcess.command = ["curl", "-fsS", "--max-time", "15",
            "https://geocoding-api.open-meteo.com/v1/search?count=1&language=en&format=json&name="
            + encodeURIComponent(root.city)];
        geoProcess.running = true;
    }

    function finishGeocode(text) {
        root.geoBusy = false;
        var data = null;
        try {
            data = JSON.parse(text);
        } catch (error) {
            data = null;
        }
        var results = data && data.results ? data.results : [];
        if (results.length === 0) {
            root.status = "error";
            root.errorText = "Location not found";
            return;
        }
        root.latitude = Number(results[0].latitude);
        root.longitude = Number(results[0].longitude);
        root.geocodedCity = root.city;
        if (!root.location)
            root.location = results[0].name || root.city;
        root.requestWeather();
    }

    function requestWeather() {
        if (root.weatherBusy)
            return;
        root.weatherBusy = true;
        var metric = root.units !== "fahrenheit";
        if (root.provider === "weatherapi") {
            weatherProcess.command = ["curl", "-fsS", "--max-time", "20",
                "https://api.weatherapi.com/v1/forecast.json?aqi=no&alerts=no"
                + "&days=4&q=" + root.latitude + "," + root.longitude
                + "&key=" + encodeURIComponent(root.apiKey)];
        } else if (root.provider === "openweathermap") {
            weatherProcess.command = ["curl", "-fsS", "--max-time", "20",
                "https://api.openweathermap.org/data/2.5/forecast?lat=" + root.latitude
                + "&lon=" + root.longitude + "&appid="
                + encodeURIComponent(root.apiKey)
                + "&units=" + (metric ? "metric" : "imperial")];
        } else {
            weatherProcess.command = ["curl", "-fsS", "--max-time", "20",
                "https://api.open-meteo.com/v1/forecast?latitude=" + root.latitude
                + "&longitude=" + root.longitude
                + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m"
                + "&daily=weather_code,temperature_2m_max,temperature_2m_min"
                + "&forecast_days=4&timezone=auto"
                + "&temperature_unit=" + (metric ? "celsius" : "fahrenheit")
                + "&wind_speed_unit=" + (metric ? "kmh" : "mph")];
        }
        weatherProcess.running = true;
    }

    function finishWeather(text) {
        root.weatherBusy = false;
        var data = null;
        try {
            data = JSON.parse(text);
        } catch (error) {
            data = null;
        }
        if (!data) {
            root.status = "error";
            root.errorText = "Unreadable weather response";
            return;
        }

        if (root.provider === "weatherapi")
            root.applyWeatherApi(data);
        else if (root.provider === "openweathermap")
            root.applyOpenWeather(data);
        else
            root.applyOpenMeteo(data);
    }

    function finishParsed(nextCurrent, nextDays, nextLocation) {
        if (!nextCurrent) {
            root.status = "error";
            root.errorText = "Weather data missing";
            return;
        }
        root.current = nextCurrent;
        root.days = nextDays;
        if (nextLocation)
            root.location = nextLocation;
        root.status = "ok";
        root.errorText = "";
        root.lastUpdated = Qt.formatTime(new Date(), "HH:mm");
    }

    function applyParsed(result) {
        if (!result)
            return root.fail("Weather data missing");
        root.finishParsed(result.current, result.days,
                          result.location || root.geocodedCity);
    }

    function applyOpenMeteo(data) {
        root.applyParsed(WeatherProviders.parseOpenMeteo(data));
    }

    function applyWeatherApi(data) {
        root.applyParsed(WeatherProviders.parseWeatherApi(
                             data, root.units === "fahrenheit"));
    }

    function applyOpenWeather(data) {
        root.applyParsed(WeatherProviders.parseOpenWeather(data));
    }

    Process {
        id: geoProcess
        stdout: StdioCollector {
            onStreamFinished: root.finishGeocode(text)
        }
        onExited: function (exitCode) {
            if (exitCode !== 0 && root.status === "loading")
                root.fail("Could not look up that location");
        }
    }

    Process {
        id: weatherProcess
        stdout: StdioCollector {
            onStreamFinished: root.finishWeather(text)
        }
        onExited: function (exitCode) {
            if (exitCode !== 0 && root.status === "loading")
                root.fail("Weather request failed");
        }
    }

    Timer {
        id: refreshTimer
        interval: Math.max(5, root.refreshMinutes) * 60000
        running: root.configured
        repeat: true
        onTriggered: root.refresh()
    }

    // Settings changes are debounced so typing a city does not fire a request
    // per keystroke.
    Timer {
        id: changeTimer
        interval: 700
        onTriggered: root.refresh()
    }

    onProviderChanged: changeTimer.restart()
    onCityChanged: changeTimer.restart()
    onApiKeyChanged: changeTimer.restart()
    onUnitsChanged: { root.refresh(); refreshTimer.restart(); }
    onRefreshMinutesChanged: refreshTimer.restart()

    Component.onCompleted: {
        if (root.configured)
            root.refresh();
        else
            root.status = "unset";
    }
}
