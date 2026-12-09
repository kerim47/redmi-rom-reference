#!/bin/bash
pkill -x tailscaled; [ -f /run/batarya.pid ] && kill $(cat /run/batarya.pid); pkill -x cron; pkill -x sshd; exit 0
