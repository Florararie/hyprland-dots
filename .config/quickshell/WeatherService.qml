import QtQuick
import Quickshell
import Quickshell.Io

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

    property string status: "idle"      // idle | unset | loading | ok | error
    property string errorText: ""
    property string location: ""
    property var current: null
    property var days: []
    property string lastUpdated: ""

    readonly property string provider: settings ? settings.weatherProvider : "open-meteo"
    readonly property string city: settings ? String(settings.weatherCity).trim() : ""
    readonly property string apiKey: settings ? String(settings.weatherApiKey).trim() : ""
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
        if (kind === "clear")
            return isDay === false ? "\ue32b" : "\ue30d";
        if (kind === "partly")
            return isDay === false ? "\ue37b" : "\ue302";
        if (kind === "cloud")
            return "\ue312";
        if (kind === "fog")
            return "\ue313";
        if (kind === "drizzle")
            return "\ue31b";
        if (kind === "rain")
            return "\ue318";
        if (kind === "showers")
            return "\ue319";
        if (kind === "thunder")
            return "\ue315";
        if (kind === "snow")
            return "\ue31a";
        return "\ue312";
    }

    function labelFor(kind) {
        switch (kind) {
        case "clear":   return "Clear";
        case "partly":  return "Partly cloudy";
        case "cloud":   return "Cloudy";
        case "fog":     return "Fog";
        case "drizzle": return "Drizzle";
        case "rain":    return "Rain";
        case "showers": return "Showers";
        case "thunder": return "Thunderstorm";
        case "snow":    return "Snow";
        default:        return "Unknown";
        }
    }

    function kindFromWmo(code, isDay) {
        var value = Number(code);
        if (value === 0)
            return isDay === false ? "clear" : "clear";
        if (value === 1 || value === 2)
            return "partly";
        if (value === 3)
            return "cloud";
        if (value === 45 || value === 48)
            return "fog";
        if (value >= 51 && value <= 57)
            return "drizzle";
        if (value >= 61 && value <= 67)
            return "rain";
        if (value >= 71 && value <= 77)
            return "snow";
        if (value >= 80 && value <= 82)
            return "showers";
        if (value === 85 || value === 86)
            return "snow";
        if (value >= 95)
            return "thunder";
        return "cloud";
    }

    function kindFromWeatherApi(code, isDay) {
        var value = Number(code);
        if (value === 1000)
            return "clear";
        if (value === 1003)
            return "partly";
        if (value === 1006 || value === 1009)
            return "cloud";
        if (value >= 1030 && value <= 1039)
            return "fog";
        if (value >= 1063 && value <= 1072)
            return "rain";
        if (value >= 1087 && value <= 1091)
            return "thunder";
        if (value >= 1114 && value <= 1117)
            return "snow";
        if (value >= 1135 && value <= 1147)
            return "fog";
        if (value >= 1150 && value <= 1153)
            return "drizzle";
        if (value >= 1168 && value <= 1171)
            return "drizzle";
        if (value >= 1180 && value <= 1201)
            return "rain";
        if (value >= 1204 && value <= 1207)
            return "showers";
        if (value >= 1210 && value <= 1237)
            return "snow";
        if (value >= 1240 && value <= 1246)
            return "showers";
        if (value >= 1249 && value <= 1264)
            return "snow";
        if (value >= 1273 && value <= 1282)
            return "thunder";
        return "cloud";
    }

    function kindFromOwm(id, isDay) {
        var value = Number(id);
        if (value === 800)
            return "clear";
        if (value === 801 || value === 802)
            return "partly";
        if (value === 803 || value === 804)
            return "cloud";
        if (value >= 700 && value < 800)
            return "fog";
        if (value >= 600 && value < 700)
            return "snow";
        if (value >= 500 && value < 600)
            return "rain";
        if (value >= 300 && value < 400)
            return "drizzle";
        if (value >= 200 && value < 300)
            return "thunder";
        return "cloud";
    }

    function dayLabel(offset) {
        if (offset === 0)
            return "Today";
        if (offset === 1)
            return "Tomorrow";
        var date = new Date();
        date.setDate(date.getDate() + offset);
        return Qt.formatDate(date, "ddd");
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

    function applyOpenMeteo(data) {
        if (!data.current)
            return root.fail("Weather data missing");
        var isDay = data.current.is_day === 1;
        var current = {
            "temp": Number(data.current.temperature_2m),
            "feels": Number(data.current.apparent_temperature),
            "kind": root.kindFromWmo(data.current.weather_code, isDay),
            "humidity": Number(data.current.relative_humidity_2m),
            "wind": Number(data.current.wind_speed_10m),
            "isDay": isDay
        };
        var nextDays = [];
        if (data.daily && data.daily.time) {
            for (var i = 0; i < data.daily.time.length; i++) {
                nextDays.push({
                    "label": root.dayLabel(i),
                    "kind": root.kindFromWmo(data.daily.weather_code[i], true),
                    "min": Number(data.daily.temperature_2m_min[i]),
                    "max": Number(data.daily.temperature_2m_max[i])
                });
            }
        }
        root.finishParsed(current, nextDays, root.geocodedCity);
    }

    function applyWeatherApi(data) {
        if (!data.current)
            return root.fail("Weather data missing");
        var isDay = data.current.is_day === 1;
        var fahrenheit = root.units === "fahrenheit";
        var current = {
            "temp": Number(fahrenheit ? data.current.temp_f : data.current.temp_c),
            "feels": Number(fahrenheit ? data.current.feelslike_f : data.current.feelslike_c),
            "kind": root.kindFromWeatherApi(data.current.condition.code, isDay),
            "humidity": Number(data.current.humidity),
            "wind": Number(fahrenheit ? data.current.wind_mph : data.current.wind_kph),
            "isDay": isDay
        };
        var nextDays = [];
        var forecast = data.forecast && data.forecast.forecastday
                ? data.forecast.forecastday : [];
        for (var i = 0; i < forecast.length; i++) {
            var day = forecast[i].day;
            nextDays.push({
                "label": root.dayLabel(i),
                "kind": root.kindFromWeatherApi(day.condition.code, true),
                "min": Number(fahrenheit ? day.mintemp_f : day.mintemp_c),
                "max": Number(fahrenheit ? day.maxtemp_f : day.maxtemp_c)
            });
        }
        root.finishParsed(current, nextDays,
                          data.location && data.location.name ? data.location.name
                                                             : root.geocodedCity);
    }

    function applyOpenWeather(data) {
        var list = data.list ? data.list : [];
        if (list.length === 0)
            return root.fail("Weather data missing");

        var first = list[0];
        var current = {
            "temp": Number(first.main.temp),
            "feels": Number(first.main.feels_like),
            "kind": root.kindFromOwm(first.weather[0].id, true),
            "humidity": Number(first.main.humidity),
            "wind": Number(first.wind ? first.wind.speed : 0),
            "isDay": true
        };

        // The free forecast endpoint is three-hourly, so fold it into days.
        var byDay = {};
        var order = [];
        for (var i = 0; i < list.length; i++) {
            var stamp = new Date(list[i].dt * 1000);
            var key = Qt.formatDate(stamp, "yyyy-MM-dd");
            if (!byDay[key]) {
                byDay[key] = {
                    "kind": root.kindFromOwm(list[i].weather[0].id, true),
                    "min": Number(list[i].main.temp_min),
                    "max": Number(list[i].main.temp_max)
                };
                order.push(key);
            } else {
                byDay[key].min = Math.min(byDay[key].min, Number(list[i].main.temp_min));
                byDay[key].max = Math.max(byDay[key].max, Number(list[i].main.temp_max));
            }
        }
        var nextDays = [];
        for (var d = 0; d < order.length && d < 4; d++) {
            var entry = byDay[order[d]];
            nextDays.push({
                "label": root.dayLabel(d),
                "kind": entry.kind,
                "min": entry.min,
                "max": entry.max
            });
        }
        root.finishParsed(current, nextDays, data.city ? data.city.name : root.geocodedCity);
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
