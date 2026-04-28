"""
Generate seed CSV files for the EdTech Event Analytics dbt project.
Run: python generate_seeds.py
Output: seeds/raw_events.csv, seeds/users.csv, seeds/schools.csv
"""
import csv
import random
import json
from datetime import datetime, timedelta
import os

random.seed(42)

OUTPUT_DIR = "seeds"

# ── Schools ──
STATES = ["TX", "CA", "FL", "NY", "IL", "GA", "OH", "PA", "NC", "AZ"]
TIERS = ["enterprise", "mid_market", "smb"]
DISTRICTS = [
    "Sunrise ISD", "Lakewood USD", "Pinecrest Schools", "Riverbend ISD",
    "Maple Valley USD", "Hilltop Charter", "Coastal Academy", "Prairie View ISD",
    "Summit Learning", "Oakridge USD", "Clearwater ISD", "Horizon Academy",
    "Greenfield USD", "Stonebridge ISD", "Northwind Charter"
]

schools = []
for i in range(1, 16):
    schools.append({
        "school_id": f"SCH-{i:03d}",
        "school_name": DISTRICTS[i - 1],
        "district": DISTRICTS[i - 1].split()[0] + " District",
        "state": random.choice(STATES),
        "tier": random.choice(TIERS),
        "contracted_seats": random.choice([50, 100, 150, 200, 300, 500]),
        "onboarded_at": (datetime(2024, 1, 1) + timedelta(days=random.randint(0, 180))).strftime("%Y-%m-%d")
    })

with open(os.path.join(OUTPUT_DIR, "schools.csv"), "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=schools[0].keys())
    w.writeheader()
    w.writerows(schools)

# ── Users ──
ROLES = ["teacher", "teacher", "teacher", "teacher", "admin", "curriculum_specialist"]
FIRST_NAMES = ["Maria", "James", "Sofia", "Liam", "Aisha", "Chen", "Priya", "Omar",
               "Emily", "Carlos", "Kenji", "Fatima", "David", "Yuki", "Rosa",
               "Andre", "Nina", "Raj", "Sarah", "Miguel", "Hana", "Thomas",
               "Lucia", "Kwame", "Grace", "Ali", "Mei", "John", "Amara", "Leo"]
LAST_NAMES = ["Garcia", "Smith", "Johnson", "Williams", "Brown", "Jones", "Davis",
              "Miller", "Wilson", "Moore", "Taylor", "Anderson", "Thomas", "Jackson",
              "White", "Harris", "Martin", "Thompson", "Robinson", "Clark"]

users = []
for i in range(1, 201):
    school = random.choice(schools)
    signup = datetime(2024, 1, 15) + timedelta(days=random.randint(0, 400))
    users.append({
        "user_id": f"USR-{i:04d}",
        "first_name": random.choice(FIRST_NAMES),
        "last_name": random.choice(LAST_NAMES),
        "email": f"user{i}@example.com",
        "role": random.choice(ROLES),
        "school_id": school["school_id"],
        "plan_type": random.choice(["basic", "premium", "premium", "enterprise"]),
        "signup_date": signup.strftime("%Y-%m-%d"),
        "is_active": random.choices([True, False], weights=[85, 15])[0]
    })

with open(os.path.join(OUTPUT_DIR, "users.csv"), "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=users[0].keys())
    w.writeheader()
    w.writerows(users)

# ── Events ──
EVENT_TYPES = [
    "page_view", "page_view", "page_view",
    "lesson_open", "lesson_open",
    "lesson_complete",
    "assessment_start", "assessment_complete",
    "dashboard_view",
    "resource_download",
    "search",
    "login", "login",
    "logout",
    "plan_create", "plan_edit", "plan_publish",
    "book_open", "book_complete",
    "music_play",
    "report_view", "report_export",
    "settings_change",
    "help_click"
]

PLATFORMS = ["web", "web", "web", "tablet", "tablet", "mobile"]
PAGES = ["/dashboard", "/lessons", "/assessments", "/reports", "/planning",
         "/library", "/settings", "/search", "/books", "/music"]
LESSON_IDS = [f"LES-{i:03d}" for i in range(1, 51)]

events = []
event_id = 0
for user in users:
    # Each user generates 20-150 events over their lifetime
    n_events = random.randint(20, 150)
    signup_dt = datetime.strptime(user["signup_date"], "%Y-%m-%d")
    max_end = datetime(2025, 4, 25)
    if signup_dt > max_end:
        continue
    days_active = (max_end - signup_dt).days
    if days_active < 1:
        continue

    session_id = None
    session_start = None

    for _ in range(n_events):
        event_id += 1
        day_offset = random.randint(0, days_active)
        hour = random.choices(range(6, 22), weights=[1,2,3,5,5,5,5,5,5,4,4,3,2,1,1,1])[0]
        minute = random.randint(0, 59)
        second = random.randint(0, 59)
        ts = signup_dt + timedelta(days=day_offset, hours=hour, minutes=minute, seconds=second)

        # Session logic: new session if >30 min gap
        if session_start is None or (ts - session_start).total_seconds() > 1800:
            session_id = f"SES-{event_id:06d}"
            session_start = ts

        event_type = random.choice(EVENT_TYPES)
        properties = {}
        if event_type in ("lesson_open", "lesson_complete"):
            properties["lesson_id"] = random.choice(LESSON_IDS)
        if event_type == "page_view":
            properties["page"] = random.choice(PAGES)
        if event_type == "search":
            properties["query"] = random.choice(["letter recognition", "math centers",
                                                   "circle time", "phonics", "social emotional",
                                                   "gross motor", "art activities", "parent letter"])
        if event_type in ("assessment_start", "assessment_complete"):
            properties["assessment_id"] = f"ASM-{random.randint(1,20):03d}"
        if event_type == "music_play":
            properties["track_id"] = f"TRK-{random.randint(1,30):03d}"

        events.append({
            "event_id": f"EVT-{event_id:07d}",
            "user_id": user["user_id"],
            "event_type": event_type,
            "event_timestamp": ts.strftime("%Y-%m-%d %H:%M:%S"),
            "platform": random.choice(PLATFORMS),
            "session_id": session_id,
            "properties": json.dumps(properties) if properties else "",
            "received_at": (ts + timedelta(seconds=random.randint(0, 5))).strftime("%Y-%m-%d %H:%M:%S")
        })

# Sort by timestamp
events.sort(key=lambda x: x["event_timestamp"])

with open(os.path.join(OUTPUT_DIR, "raw_events.csv"), "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=events[0].keys())
    w.writeheader()
    w.writerows(events)

print(f"Generated {len(schools)} schools, {len(users)} users, {len(events)} events")
print(f"Files written to {OUTPUT_DIR}/")
