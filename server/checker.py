"""Reads the CISIA CEnT-S calendar and finds CENT@HOME seats.

Only CENT@HOME rows matter here. CENT@UNI (in-person) rows are skipped.
A row counts as available when STATE says "AVAILABLE SEATS" and the
seat count is more than 0.
"""

import time

import requests
from bs4 import BeautifulSoup

# Look like a real browser, and ask for a fresh page (no cache).
# The CISIA page is often served stale, so this matters.
HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
        "AppleWebKit/537.36 (KHTML, like Gecko) "
        "Chrome/120.0.0.0 Safari/537.36"
    ),
    "Cache-Control": "no-cache",
    "Pragma": "no-cache",
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
    "Accept-Language": "en-GB,en;q=0.9",
}


def fetch_calendar_html(url, timeout=20):
    """Download the calendar page. Tries twice, returns None if both fail."""
    for attempt in (1, 2):
        try:
            # cache-buster so we never get an old copy of the page
            resp = requests.get(
                url, headers=HEADERS, params={"_cb": int(time.time())},
                timeout=timeout,
            )
            resp.raise_for_status()
            if "CENT@HOME" in resp.text and "<table" in resp.text.lower():
                return resp.text
        except requests.RequestException:
            pass
        if attempt == 1:
            time.sleep(10)
    return None


def parse_home_rows(html):
    """Pull the CENT@HOME rows out of the calendar table."""
    soup = BeautifulSoup(html, "html.parser")

    # find the table that has FORMAT and STATE columns
    table = None
    for candidate in soup.find_all("table"):
        headers = [c.get_text(" ", strip=True).upper() for c in candidate.find_all("th")]
        if "FORMAT" in headers and "STATE" in headers:
            table = candidate
            break
    if table is None:
        raise ValueError("calendar table not found")

    header_row = table.find("tr")
    headers = [
        c.get_text(" ", strip=True).upper()
        for c in header_row.find_all(["th", "td"])
    ]
    idx = {name: i for i, name in enumerate(headers)}

    rows = []
    for tr in table.find_all("tr")[1:]:
        cells = [c.get_text(" ", strip=True) for c in tr.find_all("td")]
        if len(cells) < len(headers):
            continue
        if cells[idx["FORMAT"]].strip().upper() != "CENT@HOME":
            continue  # in-person row, ignore it

        seats_raw = cells[idx["SEATS"]].strip()
        seats = int(seats_raw) if seats_raw.isdigit() else 0
        state = cells[idx["STATE"]].strip()

        rows.append({
            "university": cells[idx["UNIVERSITY"]].strip(),
            "city": cells[idx["CITY"]].strip(),
            "booking_deadline": cells[idx["BOOKINGS DEADLINE"]].strip(),
            "seats": seats,
            "state": state,
            "date": cells[idx["DATE"]].strip(),
            # "NOT LONGER AVAILABLE" does not contain "AVAILABLE SEATS",
            # so this check is safe.
            "available": "AVAILABLE SEATS" in state.upper() and seats > 0,
        })
    return rows
