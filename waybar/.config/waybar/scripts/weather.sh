#!/usr/bin/env bash
#
# weather.sh - current weather for the waybar `custom/weather` module (Wi-Fi name or ipinfo.io + Open-Meteo)
#
# Usage:
#   weather.sh status   JSON for waybar: weather icon, temperature and city
#   weather.sh pad      JSON for waybar's custom/weather-pad: blank room before the center group
#   weather.sh city     the city, then on a second line how it was found: wifi, ip or default
#
# What leaves the computer: nothing to ipinfo.io on a known Wi-Fi (see below);
# the city name to Open-Meteo's geocoder, once per city (PLACES keeps the
# answer); then every half hour the city's coordinates to Open-Meteo's
# forecast. Open-Meteo is free and needs no key. wttr.in was used until
# December 2026, when it answered "weather data source not available" for days.

# Known Wi-Fi networks (SSID) and their city. They come first: on one of them,
# the city is exact and nothing is sent to ipinfo.io. ipinfo.io guesses the city
# from the IP address, which belongs to the internet provider: its guess can be
# hundreds of kilometres off. Name of the current Wi-Fi: iw dev wlan0 link
# The table is in CITIES_FILE, kept out of the dotfiles repository (it is
# public, and a Wi-Fi name with its town points to a home). It holds:
#   CITIES=(["MyWifi"]="Paris" ["Office Wi-Fi"]="Lyon")
CITIES_FILE=~/.config/waybar/weather_cities.sh
declare -A CITIES=()
# shellcheck source=/dev/null
[[ -r $CITIES_FILE ]] && source "$CITIES_FILE"
# Used when the Wi-Fi is unknown and ipinfo.io does not answer
DEFAULT_CITY="Chelles"
# The last text shown, and the characters after its icon in the longest one at
# home: "-12°C Vaires-sur-Marne". A longer city moves the date a little
LAST_TEXT="${XDG_RUNTIME_DIR:-/tmp}/waybar-weather"
WEATHER_WIDTH=22
# Coordinates of the cities already looked up, one "city<TAB>latitude<TAB>longitude" per line
PLACES="${XDG_CACHE_HOME:-$HOME/.cache}/waybar-weather-places"

usage() { sed -n 's/^#   /  /p' "$0" >&2; }

# Print the city, then how it was found. The Wi-Fi name is readable without root.
find_city() {
    local interface ssid city
    for interface in $(iw dev | awk '$1 == "Interface" { print $2 }'); do
        ssid=$(iw dev "$interface" link | sed -n 's/^\s*SSID: //p')
        if [[ -n $ssid && -n ${CITIES[$ssid]:-} ]]; then
            printf '%s\nwifi\n' "${CITIES[$ssid]}"
            return
        fi
    done

    city=$(curl -s -m 5 https://ipinfo.io/city 2>/dev/null)
    if [[ -n $city ]]; then
        printf '%s\nip\n' "$city"
    else
        printf '%s\ndefault\n' "$DEFAULT_CITY"
    fi
}

# Print "latitude longitude" of a city: from PLACES, else from Open-Meteo's
# geocoder (the most populated town of that name), then kept in PLACES.
coordinates() {
    local city=$1 place
    place=$(awk -F '\t' -v city="$city" '$1 == city { print $2, $3; exit }' "$PLACES" 2>/dev/null)
    if [[ -z $place ]]; then
        place=$(curl -s -f -m 5 -G https://geocoding-api.open-meteo.com/v1/search \
            --data-urlencode "name=$city" -d count=1 2>/dev/null |
            jq -r '.results[0] // empty | "\(.latitude) \(.longitude)"' 2>/dev/null)
        [[ -n $place ]] || return 1
        mkdir -p "${PLACES%/*}"
        printf '%s\t%s\t%s\n' "$city" "${place% *}" "${place#* }" >> "$PLACES"
    fi
    printf '%s\n' "$place"
}

# Print the weather icon and the temperature of a city, such as "⛅️ +7°C". The
# icons are the ones wttr.in drew, picked from the WMO weather code.
current_weather() {
    local place
    place=$(coordinates "$1") || return 1
    curl -s -f -m 5 -G https://api.open-meteo.com/v1/forecast \
        -d "latitude=${place% *}" -d "longitude=${place#* }" \
        -d current=temperature_2m,weather_code 2>/dev/null |
        jq -r '
            def icon:
                if IN(0, 1) then "☀️"
                elif . == 2 then "⛅️"
                elif . == 3 then "☁️"
                elif IN(45, 48) then "🌫"
                elif IN(51, 53, 61, 80) then "🌦"
                elif IN(55, 56, 57, 63, 65, 66, 67, 81, 82) then "🌧"
                elif IN(71, 77, 85) then "🌨"
                elif IN(73, 75, 86) then "❄️"
                elif . == 95 then "🌩"
                elif IN(96, 99) then "⛈"
                else "✨" end;
            # Zero has no sign, other temperatures have one: +7°C, -3°C
            def temperature:
                round | if . > 0 then "+\(.)°C" elif . == 0 then "0°C" else "\(.)°C" end;
            .current // empty
            | "\(.weather_code | icon) \(.temperature_2m | temperature)"' 2>/dev/null
}

status() {
    local city weather text
    city=$(find_city | head -n 1)
    weather=$(current_weather "$city")
    if [[ -z $weather ]]; then
        text="󰖐 N/A"
    else
        text="$weather $city"
    fi
    jq -c -n --arg text "$text" '{text: $text}'
    # For custom/weather-pad, which then reads it again (signal 13)
    printf '%s\n' "$text" > "$LAST_TEXT"
    pkill -RTMIN+13 -x waybar
}

# The date starts at the center of the screen, and GTK centers the whole group:
# a shorter weather text would move that start. custom/weather-pad, at the far
# left of the group, adds the missing characters as spaces (the bar's font is
# monospaced, so a space is as wide as a letter). Blank and out of the way, it
# keeps every visible gap the same. Counted after the icon: the icon is an
# emoji, as wide whichever it is.
pad() {
    local text rest
    text=$(cat "$LAST_TEXT" 2>/dev/null)
    rest=${text#* }
    local missing=$((WEATHER_WIDTH - ${#rest}))
    ((missing < 0)) && missing=0
    printf -v rest '%*s' "$missing" ''
    jq -c -n --arg text "$rest" '{text: $text}'
}

case ${1:-} in
    status) status ;;
    pad)    pad ;;
    city)   find_city ;;
    *)      usage; exit 1 ;;
esac
