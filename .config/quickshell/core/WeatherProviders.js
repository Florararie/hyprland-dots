// Pure helpers for the weather providers: condition mapping, glyphs and
// payload normalisation. Kept out of WeatherService.qml so provider quirks
// stay in one place.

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


function parseOpenMeteo(data) {
    if (!data || !data.current)
        return null;
    var isDay = data.current.is_day === 1;
    var current = {
        "temp": Number(data.current.temperature_2m),
        "feels": Number(data.current.apparent_temperature),
        "kind": kindFromWmo(data.current.weather_code, isDay),
        "humidity": Number(data.current.relative_humidity_2m),
        "wind": Number(data.current.wind_speed_10m),
        "isDay": isDay
    };
    var days = [];
    if (data.daily && data.daily.time) {
        for (var i = 0; i < data.daily.time.length; i++) {
            days.push({
                "label": dayLabel(i),
                "kind": kindFromWmo(data.daily.weather_code[i], true),
                "min": Number(data.daily.temperature_2m_min[i]),
                "max": Number(data.daily.temperature_2m_max[i])
            });
        }
    }
    return { "current": current, "days": days, "location": null };
}

function parseWeatherApi(data, fahrenheit) {
    if (!data || !data.current)
        return null;
    var isDay = data.current.is_day === 1;
    var current = {
        "temp": Number(fahrenheit ? data.current.temp_f : data.current.temp_c),
        "feels": Number(fahrenheit ? data.current.feelslike_f : data.current.feelslike_c),
        "kind": kindFromWeatherApi(data.current.condition.code, isDay),
        "humidity": Number(data.current.humidity),
        "wind": Number(fahrenheit ? data.current.wind_mph : data.current.wind_kph),
        "isDay": isDay
    };
    var days = [];
    var forecast = data.forecast && data.forecast.forecastday
            ? data.forecast.forecastday : [];
    for (var i = 0; i < forecast.length; i++) {
        var day = forecast[i].day;
        days.push({
            "label": dayLabel(i),
            "kind": kindFromWeatherApi(day.condition.code, true),
            "min": Number(fahrenheit ? day.mintemp_f : day.mintemp_c),
            "max": Number(fahrenheit ? day.maxtemp_f : day.maxtemp_c)
        });
    }
    return {
        "current": current,
        "days": days,
        "location": data.location && data.location.name ? data.location.name : null
    };
}

function parseOpenWeather(data) {
    var list = data && data.list ? data.list : [];
    if (list.length === 0)
        return null;

    var first = list[0];
    var current = {
        "temp": Number(first.main.temp),
        "feels": Number(first.main.feels_like),
        "kind": kindFromOwm(first.weather[0].id, true),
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
                "kind": kindFromOwm(list[i].weather[0].id, true),
                "min": Number(list[i].main.temp_min),
                "max": Number(list[i].main.temp_max)
            };
            order.push(key);
        } else {
            byDay[key].min = Math.min(byDay[key].min, Number(list[i].main.temp_min));
            byDay[key].max = Math.max(byDay[key].max, Number(list[i].main.temp_max));
        }
    }
    var days = [];
    for (var d = 0; d < order.length && d < 4; d++) {
        var entry = byDay[order[d]];
        days.push({
            "label": dayLabel(d),
            "kind": entry.kind,
            "min": entry.min,
            "max": entry.max
        });
    }
    return {
        "current": current,
        "days": days,
        "location": data.city ? data.city.name : null
    };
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
