
import os
import mysql.connector
import re

from pathlib import Path
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

load_dotenv(Path(__file__).parent / ".env")

app = FastAPI()
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5173", "http://127.0.0.1:5173"],
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE"],
    allow_headers=["*"],
)

class ParkingLotCreate(BaseModel):
    lot_name: str
    address: str
    lot_type: str
    hourly_rate: float

@app.get("/api/lots")
def get_lots():
    connection = mysql.connector.connect(
        host=os.getenv("DB_HOST"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_NAME")
    )

    cursor = connection.cursor(dictionary=True)

    try:
        cursor.execute("SELECT * FROM PARKING_LOT")
        lots = cursor.fetchall()
        return lots
    finally:
        cursor.close()
        connection.close()

# Parking Spaces API
@app.get("/api/spaces")
def get_spaces():
    connection = mysql.connector.connect(
        host=os.getenv("DB_HOST"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_NAME")
    )

    cursor = connection.cursor(dictionary=True)

    try:
        cursor.execute("SELECT * FROM PARKING_SPACE")
        spaces = cursor.fetchall()
        return spaces
    finally:
        cursor.close()
        connection.close()

# Parking Sessions API
@app.get("/api/sessions")
def get_sessions():
    connection = mysql.connector.connect(
        host=os.getenv("DB_HOST"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_NAME")
    )

    cursor = connection.cursor(dictionary=True)

    try:
        cursor.execute("SELECT * FROM PARKING_SESSION")
        sessions = cursor.fetchall()
        return sessions
    finally:
        cursor.close()
        connection.close()

# POST endpoint for Parking Lots
@app.post("/api/lots")
def create_lot(lot: ParkingLotCreate):
    connection = None
    cursor = None

    try:
        connection = mysql.connector.connect(
            host=os.getenv("DB_HOST"),
            user=os.getenv("DB_USER"),
            password=os.getenv("DB_PASSWORD"),
            database=os.getenv("DB_NAME")
        )

        cursor = connection.cursor()

        query = """
            INSERT INTO PARKING_LOT
            (lot_name, address, lot_type, hourly_rate)
            VALUES (%s, %s, %s, %s)
        """

        values = (
            lot.lot_name,
            lot.address,
            lot.lot_type,
            lot.hourly_rate
        )

        cursor.execute(query, values)
        connection.commit()

        return {
            "message": "Parking lot created successfully",
            "lot_id": cursor.lastrowid
        }

    except mysql.connector.Error:
        if connection is not None:
            connection.rollback()
        raise HTTPException(
            status_code=500,
            detail="Could not create parking lot"
        )

    finally:
        if cursor is not None:
            cursor.close()
        if connection is not None:
            connection.close()

# Update Parking Lot
@app.put("/api/lots/{lot_id}")
def update_lot(lot_id: int, lot: ParkingLotCreate):
    connection = None
    cursor = None

    try:
        connection = mysql.connector.connect(
            host=os.getenv("DB_HOST"),
            user=os.getenv("DB_USER"),
            password=os.getenv("DB_PASSWORD"),
            database=os.getenv("DB_NAME")
        )

        cursor = connection.cursor()

        query = """
            UPDATE PARKING_LOT
            SET lot_name = %s,
                address = %s,
                lot_type = %s,
                hourly_rate = %s
            WHERE lot_id = %s
        """

        values = (
            lot.lot_name,
            lot.address,
            lot.lot_type,
            lot.hourly_rate,
            lot_id
        )

        cursor.execute(query, values)

        if cursor.rowcount == 0:
            cursor.execute(
                "SELECT lot_id FROM PARKING_LOT WHERE lot_id = %s",
                (lot_id,)
            )

            if cursor.fetchone() is None:
                raise HTTPException(
                    status_code=404,
                    detail="Parking lot not found"
                )

        connection.commit()

        return {
            "message": "Parking lot updated successfully",
            "lot_id": lot_id
        }

    except mysql.connector.Error:
        if connection is not None:
            connection.rollback()

        raise HTTPException(
            status_code=500,
            detail="Could not update parking lot"
        )

    finally:
        if cursor is not None:
            cursor.close()
        if connection is not None:
            connection.close()

# Delete Parking Lot
@app.delete("/api/lots/{lot_id}")
def delete_lot(lot_id: int):
    connection = None
    cursor = None

    try:
        connection = mysql.connector.connect(
            host=os.getenv("DB_HOST"),
            user=os.getenv("DB_USER"),
            password=os.getenv("DB_PASSWORD"),
            database=os.getenv("DB_NAME")
        )

        cursor = connection.cursor()

        # Check whether the parking lot exists
        cursor.execute(
            "SELECT lot_id FROM PARKING_LOT WHERE lot_id = %s",
            (lot_id,)
        )

        if cursor.fetchone() is None:
            raise HTTPException(
                status_code=404,
                detail="Parking lot not found"
            )

        # Delete the selected parking lot
        cursor.execute(
            "DELETE FROM PARKING_LOT WHERE lot_id = %s",
            (lot_id,)
        )

        connection.commit()

        return {
            "message": "Parking lot deleted successfully",
            "lot_id": lot_id
        }

    except mysql.connector.IntegrityError:
        if connection is not None:
            connection.rollback()

        raise HTTPException(
            status_code=409,
            detail="Cannot delete this parking lot because other records reference it"
        )

    except mysql.connector.Error:
        if connection is not None:
            connection.rollback()

        raise HTTPException(
            status_code=500,
            detail="Could not delete parking lot"
        )

    finally:
        if cursor is not None:
            cursor.close()
        if connection is not None:
            connection.close()

# Get Available Parking Spaces
@app.get("/api/queries/available-spaces")
def get_available_spaces():
    connection = None
    cursor = None

    try:
        connection = mysql.connector.connect(
            host=os.getenv("DB_HOST"),
            user=os.getenv("DB_USER"),
            password=os.getenv("DB_PASSWORD"),
            database=os.getenv("DB_NAME")
        )

        cursor = connection.cursor(dictionary=True)

        query = """
            SELECT
                l.lot_id,
                l.lot_name,
                COUNT(s.space_number) AS available_spaces
            FROM PARKING_LOT l
            LEFT JOIN PARKING_SPACE s
                ON l.lot_id = s.lot_id
                AND s.status = 'ACTIVE'
            GROUP BY l.lot_id, l.lot_name
            ORDER BY l.lot_id
        """

        cursor.execute(query)
        results = cursor.fetchall()

        return results

    except mysql.connector.Error:
        raise HTTPException(
            status_code=500,
            detail="Failed to execute query"
        )

    finally:
        if cursor is not None:
            cursor.close()
        if connection is not None:
            connection.close()


# Advanced queries from Assignment 5
ADVANCED_QUERY_NAMES = {
    1: "Reservation vs. Actual Parking",
    2: "Daily Revenue Trend per Lot",
    3: "Driver Usage Segmentation",
    4: "Congestion Escalation",
    5: "Garage-Only Vehicles",
    6: "Support Timeline for Declined Payments",
    7: "Peak-Hour Occupancy per Lot",
    8: "Parking Space Scorecard"
}



def load_advanced_queries():
    sql_file = (
        Path(__file__).resolve().parent.parent
        / "database"
        / "advanced_queries.sql"
    )

    sql_text = sql_file.read_text(encoding="utf-8")

    # Split the file at each A1-A8 section heading
    sections = re.split(
        r"(?m)^\s*--\s*A([1-8]):[^\n]*$",
        sql_text
    )

    queries = {}

    for index in range(1, len(sections), 2):
        query_id = int(sections[index])
        section = sections[index + 1]

        # Remove all full-line SQL comments
        lines = [
            line for line in section.splitlines()
            if line.strip()
            and not line.lstrip().startswith("--")
        ]

        sql = "\n".join(lines).strip().rstrip(";").strip()

        queries[query_id] = sql

    return queries


# Execute advanced query
@app.get("/api/queries/advanced/{query_id}")
def execute_advanced_query(query_id: int):
    if query_id not in ADVANCED_QUERY_NAMES:
        raise HTTPException(
            status_code=404,
            detail="Query not found"
        )

    try:
        queries = load_advanced_queries()
    except OSError:
        raise HTTPException(
            status_code=500,
            detail="Could not load advanced SQL queries"
        )

    if query_id not in queries:
        raise HTTPException(
            status_code=404,
            detail="SQL query not found in file"
        )

    connection = None
    cursor = None

    try:
        connection = mysql.connector.connect(
            host=os.getenv("DB_HOST"),
            user=os.getenv("DB_USER"),
            password=os.getenv("DB_PASSWORD"),
            database=os.getenv("DB_NAME")
        )

        cursor = connection.cursor(dictionary=True)

        cursor.execute(queries[query_id])
        results = cursor.fetchall()

        # Convert dates and Decimal values for JSON
        from fastapi.encoders import jsonable_encoder

        return {
            "query_id": query_id,
            "query_name": ADVANCED_QUERY_NAMES[query_id],
            "columns": list(cursor.column_names),
            "rows": jsonable_encoder(results)
        }

    
    except mysql.connector.Error as error:
        print("MySQL Error:", error)

        raise HTTPException(
            status_code=500,
            detail=str(error)
        )

    finally:
        if cursor is not None:
            cursor.close()
        if connection is not None:
            connection.close()
