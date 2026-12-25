#!/bin/bash
# weather.sh — OpenWeatherMap current weather (with sunrise/sunset) and a daily
# forecast (up to 6 days from the free 5-day/3-hour API), with IP geolocation.
# API key and fallback location are read from private/private.json.

SHELL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PRIVATE_FILE="$SHELL_DIR/private/private.json"

API_KEY=$(jq -r '.weatherApiKey // ""' "$PRIVATE_FILE" 2>/dev/null)
FALLBACK_LOCATION=$(jq -c '{
    lat:  (.weatherFallbackLat  // 0),
    lon:  (.weatherFallbackLon  // 0),
    city: (.weatherFallbackCity // "Unknown"),
    fetched_at: 0
}' "$PRIVATE_FILE" 2>/dev/null || echo '{"lat":0,"lon":0,"city":"Unknown","fetched_at":0}')

CACHE_DIR="$SHELL_DIR/.cache"
CACHE_CURRENT="$CACHE_DIR/weather_current.json"
CACHE_FORECAST="$CACHE_DIR/weather_forecast.json"
CACHE_LOCATION="$CACHE_DIR/weather_location.json"

CACHE_WEATHER=1800
CACHE_LOC=3600

mkdir -p "$CACHE_DIR"

# ── HELPERS ────────────────────────────────────────────────────────────────────

# FIX: use { } not BEGIN { } — BEGIN block doesn't read stdin
round() { awk '{t=sprintf("%.0f",$1); print (t=="-0"?"0":t)}'; }

is_cache_valid() {
    local file="$1" max_age="$2"
    [ -f "$file" ] || return 1
    local ts; ts=$(jq -r '.fetched_at // 0' "$file" 2>/dev/null)
    [[ "$ts" =~ ^[0-9]+$ ]] || return 1
    [ $(( $(date +%s) - ts )) -lt "$max_age" ]
}

# ── GEOLOCATION ────────────────────────────────────────────────────────────────

get_location() {
    if is_cache_valid "$CACHE_LOCATION" "$CACHE_LOC"; then
        cat "$CACHE_LOCATION"; return
    fi

    local response; response=$(curl -sf --max-time 5 "http://ip-api.com/json?fields=lat,lon,city,status" 2>/dev/null)
    local curl_exit=$?
    local ok=0
    if [ $curl_exit -eq 0 ] && [ -n "$response" ]; then
        [ "$(echo "$response" | jq -r '.status // "fail"')" = "success" ] && ok=1
    fi

    if [ "$ok" -eq 0 ]; then
        [ -f "$CACHE_LOCATION" ] && cat "$CACHE_LOCATION" || echo "$FALLBACK_LOCATION"
        return
    fi

    local now; now=$(date +%s)
    local output; output=$(echo "$response" | jq --argjson now "$now" '. + {fetched_at: $now}')
    echo "$output" > "$CACHE_LOCATION"
    echo "$output"
}

# ── FETCH CURRENT ──────────────────────────────────────────────────────────────

fetch_current() {
    local loc; loc=$(get_location)
    local lat; lat=$(echo "$loc" | jq -r '.lat')
    local lon; lon=$(echo "$loc" | jq -r '.lon')
    local city; city=$(echo "$loc" | jq -r '.city')

    local response; response=$(curl -sf --max-time 5 \
        "https://api.openweathermap.org/data/2.5/weather?lat=${lat}&lon=${lon}&units=metric&appid=${API_KEY}" 2>/dev/null)
    local curl_exit=$?

    local ok=0
    if [ $curl_exit -eq 0 ] && [ -n "$response" ]; then
        [ "$(echo "$response" | jq -r '.cod // 200')" = "200" ] && ok=1
    fi

    if [ "$ok" -eq 0 ]; then
        [ -f "$CACHE_CURRENT" ] && jq 'del(.fetched_at)' "$CACHE_CURRENT" \
            || echo "{\"temp\":\"--\",\"feels\":\"--\",\"desc\":\"Offline\",\"id\":0,\"humid\":\"--\",\"wind\":\"--\",\"city\":\"$city\"}"
        return
    fi

    local temp;  temp=$(echo  "$response" | jq -r '.main.temp       // 0' | round)
    local feels; feels=$(echo "$response" | jq -r '.main.feels_like // 0' | round)
    local humid; humid=$(echo "$response" | jq -r '.main.humidity   // 0')
    local wind;  wind=$(echo  "$response" | jq -r '.wind.speed      // 0' | awk '{printf "%.0f", $1 * 3.6}')
    local desc;  desc=$(echo  "$response" | jq -r '.weather[0].description // "Unknown"')
    local id;    id=$(echo    "$response" | jq -r '.weather[0].id   // 800')
    local sunrise; sunrise=$(echo "$response" | jq -r '.sys.sunrise // 0')
    local sunset;  sunset=$(echo  "$response" | jq -r '.sys.sunset  // 0')
    desc=$(echo "$desc" | sed 's/^\(.\)/\U\1/')

    local now; now=$(date +%s)
    jq -n \
        --arg temp   "$temp" \
        --arg feels  "$feels" \
        --arg desc   "$desc" \
        --argjson id "$id" \
        --arg humid  "${humid}%" \
        --arg wind   "${wind} km/h" \
        --arg city   "$city" \
        --argjson sunrise "$sunrise" \
        --argjson sunset  "$sunset" \
        --argjson fetched_at "$now" \
        '{temp:$temp,feels:$feels,desc:$desc,id:$id,humid:$humid,wind:$wind,city:$city,sunrise:$sunrise,sunset:$sunset,fetched_at:$fetched_at}' \
        | tee "$CACHE_CURRENT" | jq 'del(.fetched_at)'
}

# ── FETCH FORECAST ─────────────────────────────────────────────────────────────

fetch_forecast() {
    local loc; loc=$(get_location)
    local lat; lat=$(echo "$loc" | jq -r '.lat')
    local lon; lon=$(echo "$loc" | jq -r '.lon')

    local response; response=$(curl -sf --max-time 5 \
        "https://api.openweathermap.org/data/2.5/forecast?lat=${lat}&lon=${lon}&units=metric&cnt=40&appid=${API_KEY}" 2>/dev/null)
    local curl_exit=$?

    local ok=0
    if [ $curl_exit -eq 0 ] && [ -n "$response" ]; then
        [ "$(echo "$response" | jq -r '.cod // "200"')" = "200" ] && ok=1
    fi

    if [ "$ok" -eq 0 ]; then
        [ -f "$CACHE_FORECAST" ] && jq 'del(.fetched_at)' "$CACHE_FORECAST" || echo '{"days":[]}'
        return
    fi

    local now; now=$(date +%s)
    echo "$response" | jq --argjson now "$now" '
        .list | map({
            date: (.dt_txt | split(" ")[0]),
            hour: (.dt_txt | split(" ")[1] | split(":")[0] | tonumber),
            temp_max: .main.temp_max,
            temp_min: .main.temp_min,
            desc: .weather[0].description,
            id: .weather[0].id
        })
        | group_by(.date)
        | map(
            ( . | min_by((.hour - 12) | fabs) ) as $noon |
            {
                date:     .[0].date,
                temp_max: ([.[].temp_max] | max | ceil),
                temp_min: ([.[].temp_min] | min | floor),
                desc:     ($noon.desc | . as $d | $d[0:1] | ascii_upcase + ($d[1:])),
                id:       $noon.id
            }
        )
        | .[0:7]
        | {days: ., fetched_at: $now}
    ' | tee "$CACHE_FORECAST" | jq 'del(.fetched_at)'
}

# ── MAIN ───────────────────────────────────────────────────────────────────────

case "${1:-current}" in
    current)
        is_cache_valid "$CACHE_CURRENT" "$CACHE_WEATHER" \
            && jq 'del(.fetched_at)' "$CACHE_CURRENT" \
            || fetch_current ;;
    forecast)
        is_cache_valid "$CACHE_FORECAST" "$CACHE_WEATHER" \
            && jq 'del(.fetched_at)' "$CACHE_FORECAST" \
            || fetch_forecast ;;
    *)
        echo "Usage: $0 [current|forecast]" >&2
        exit 1 ;;
esac
