#!/usr/bin/env bash

# Fires once a minute via sketchybar's internal scheduler (update_freq=60),
# not a polling loop in shell.
sketchybar --set "$NAME" label="$(date '+%H:%M')"
