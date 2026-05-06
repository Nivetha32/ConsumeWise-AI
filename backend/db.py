import sqlite3
import os
import json

# --- Try loading MongoDB ---
MONGO_AVAILABLE = False
try:
    import pymongo
    MONGO_URI = os.getenv("MONGODB_URI", "mongodb://localhost:27017")
    mongo_client = pymongo.MongoClient(MONGO_URI, serverSelectionTimeoutMS=1500)
    mongo_db = mongo_client["nutrivisionx_db"]
    mongo_client.server_info() # Trigger connection check
    MONGO_AVAILABLE = True
    print(f"✅ MongoDB successfully connected at {MONGO_URI}. Dual-database mode activated.")
except Exception as e:
    print(f"⚠️ MongoDB not detected ({e}). Falling back to SQLite only mode.")

DB_PATH = os.getenv("DB_PATH", "app.db")

# --- Initialize Database (SQLite) ---
def init_db():
    conn = sqlite3.connect(DB_PATH, timeout=15)
    cur = conn.cursor()

    # Users table
    cur.execute("""
    CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE,
        email TEXT UNIQUE,
        password TEXT,
        diabetic INTEGER DEFAULT 0,
        hypertension INTEGER DEFAULT 0,
        calorie_conscious INTEGER DEFAULT 0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
    """)

    # Searches table
    cur.execute("""
    CREATE TABLE IF NOT EXISTS searches (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        query TEXT,
        product_barcode TEXT,
        searched_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id)
    )
    """)

    # Scans table
    cur.execute("""
    CREATE TABLE IF NOT EXISTS scans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        product_barcode TEXT,
        risk_level TEXT,
        scanned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id)
    )
    """)

    conn.commit()
    conn.close()

# --- USERS ---
def save_user(user: dict):
    conn = sqlite3.connect(DB_PATH, timeout=15)
    cur = conn.cursor()
    try:
        cur.execute("""
            INSERT INTO users (username, email, password, diabetic, hypertension, calorie_conscious)
            VALUES (?, ?, ?, ?, ?, ?)
        """, (
            user["username"],
            user["email"],
            user["password"],
            int(user.get("diabetic", False)),
            int(user.get("hypertension", False)),
            int(user.get("calorie_conscious", False))
        ))
        conn.commit()
        uid = cur.lastrowid
        
        # --- MongoDB Sync ---
        if MONGO_AVAILABLE:
            try:
                user_copy = user.copy()
                user_copy['sqlite_id'] = uid
                mongo_db.users.insert_one(user_copy)
            except Exception as e:
                print(f"MongoDB Sync Error: {e}")

        return uid
    except sqlite3.IntegrityError:
        return -1 # indicates conflict
    finally:
        conn.close()
    return uid

def get_users(limit: int = 50):
    conn = sqlite3.connect(DB_PATH, timeout=15)
    cur = conn.cursor()
    cur.execute("SELECT id, username, email, diabetic, hypertension, calorie_conscious, created_at FROM users ORDER BY id DESC LIMIT ?", (limit,))
    rows = cur.fetchall()
    conn.close()
    return [dict(id=r[0], username=r[1], email=r[2], diabetic=r[3], hypertension=r[4], calorie_conscious=r[5], created_at=r[6]) for r in rows]

def get_user_by_id(user_id: int):
    conn = sqlite3.connect(DB_PATH, timeout=15)
    cur = conn.cursor()
    cur.execute("SELECT id, username, email, diabetic, hypertension, calorie_conscious FROM users WHERE id=?", (user_id,))
    row = cur.fetchone()
    conn.close()
    if row:
        return dict(id=row[0], username=row[1], email=row[2], diabetic=row[3], hypertension=row[4], calorie_conscious=row[5])
    return None

def authenticate_user(username: str, password_attempt: str):
    conn = sqlite3.connect(DB_PATH, timeout=15)
    cur = conn.cursor()
    cur.execute("SELECT id, username FROM users WHERE username=? AND email=?", (username, password_attempt))
    row = cur.fetchone()
    conn.close()
    if row:
        return dict(id=row[0], username=row[1])
    return None

# --- SEARCHES ---
def save_search(search: dict):
    conn = sqlite3.connect(DB_PATH, timeout=15)
    cur = conn.cursor()
    cur.execute("INSERT INTO searches (user_id, query, product_barcode) VALUES (?, ?, ?)",
                (search["user_id"], search["query"], search["product_barcode"]))
    conn.commit()
    sid = cur.lastrowid
    conn.close()
    
    # --- MongoDB Sync ---
    if MONGO_AVAILABLE:
        try:
            search_copy = search.copy()
            search_copy['sqlite_id'] = sid
            mongo_db.searches.insert_one(search_copy)
        except:
            pass

    return sid

def get_searches(user_id: int, limit: int = 50):
    conn = sqlite3.connect(DB_PATH, timeout=15)
    cur = conn.cursor()
    cur.execute("SELECT query, product_barcode, searched_at FROM searches WHERE user_id=? ORDER BY id DESC LIMIT ?", (user_id, limit))
    rows = cur.fetchall()
    conn.close()
    return [dict(query=r[0], product_barcode=r[1], searched_at=r[2]) for r in rows]

# --- SCANS ---
def save_scan(scan: dict):
    conn = sqlite3.connect(DB_PATH, timeout=15)
    cur = conn.cursor()
    cur.execute("INSERT INTO scans (user_id, product_barcode, risk_level) VALUES (?, ?, ?)",
                (scan["user_id"], scan["product_barcode"], scan["risk_level"]))
    conn.commit()
    sid = cur.lastrowid
    conn.close()

    # --- MongoDB Sync ---
    if MONGO_AVAILABLE:
        try:
            scan_copy = scan.copy()
            scan_copy['sqlite_id'] = sid
            mongo_db.scans.insert_one(scan_copy)
        except:
            pass

    return sid

def get_scans(user_id: int = None, limit: int = 50):
    conn = sqlite3.connect(DB_PATH, timeout=15)
    cur = conn.cursor()
    if user_id:
        cur.execute("SELECT product_barcode, risk_level, scanned_at FROM scans WHERE user_id=? ORDER BY id DESC LIMIT ?", (user_id, limit))
    else:
        cur.execute("SELECT product_barcode, risk_level, scanned_at FROM scans ORDER BY id DESC LIMIT ?", (limit,))
    rows = cur.fetchall()
    conn.close()
    return [dict(product_barcode=r[0], risk_level=r[1], scanned_at=r[2]) for r in rows]
