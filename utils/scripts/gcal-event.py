#!/usr/bin/env python3
"""gcal-event.py — act on one Google Calendar event by its id.

gcalcli can only delete by text search, which hits every event with the same
title. This helper reuses gcalcli's stored OAuth credentials and calls the
Calendar API directly, so exactly one event is touched.

Usage:
    gcal-event.py get    CALENDAR EVENT_ID   # print the event's summary (read-only)
    gcal-event.py delete CALENDAR EVENT_ID

CALENDAR is the calendar name as gcalcli prints it (its summary) or its id.
"""

import pickle
import sys

from gcalcli import env
from google.auth.transport.requests import Request
from googleapiclient.discovery import build


def service():
    with env.data_file_paths("oauth")[0].open("rb") as f:
        creds = pickle.load(f)
    if creds.expired:
        creds.refresh(Request())
    return build("calendar", "v3", credentials=creds, cache_discovery=False)


def calendar_id(svc, name):
    page = None
    while True:
        resp = svc.calendarList().list(pageToken=page).execute()
        for cal in resp.get("items", []):
            if name in (cal.get("id"), cal.get("summary")):
                return cal["id"]
        page = resp.get("nextPageToken")
        if not page:
            sys.exit(f"calendar not found: {name}")


def main():
    if len(sys.argv) != 4 or sys.argv[1] not in ("get", "delete"):
        sys.exit(__doc__)
    action, cal_name, event_id = sys.argv[1:]
    svc = service()
    cal = calendar_id(svc, cal_name)
    if action == "get":
        evt = svc.events().get(calendarId=cal, eventId=event_id).execute()
        print(evt.get("summary", ""))
    else:
        svc.events().delete(calendarId=cal, eventId=event_id).execute()


if __name__ == "__main__":
    main()
