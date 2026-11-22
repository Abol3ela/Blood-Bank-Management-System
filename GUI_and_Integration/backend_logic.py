import re
import pyodbc


class BloodBankBackend:
    """
    SQL Server (T-SQL) Backend Layer for Blood Bank Management System.
    Connects to BloodBankDB using Windows Authentication via pyodbc.
    """

    def __init__(self, server=r"LAPTOP-3FLNSMA1", database="BloodBankDB"):
        self.server = server
        self.database = database
        self.driver = self._detect_odbc_driver()
        self.conn_str = self._build_connection_string()

    def _detect_odbc_driver(self):
        installed = pyodbc.drivers()
        preferred = [
            "ODBC Driver 18 for SQL Server",
            "ODBC Driver 17 for SQL Server",
            "ODBC Driver 13 for SQL Server",
            "SQL Server Native Client 11.0",
            "SQL Server",
        ]
        for drv in preferred:
            if drv in installed:
                return drv
        return "ODBC Driver 17 for SQL Server"

    def _build_connection_string(self):
        extra = "TrustServerCertificate=yes;" if "18" in self.driver else ""
        return (
            f"DRIVER={{{self.driver}}};"
            f"SERVER={self.server};"
            f"DATABASE={self.database};"
            f"Trusted_Connection=yes;"
            f"{extra}"
        )

    def get_connection(self):
        return pyodbc.connect(self.conn_str, timeout=5)

    def test_connection(self):
        try:
            with self.get_connection() as conn:
                cur = conn.cursor()
                cur.execute("SELECT DB_NAME()")
                db_name = cur.fetchone()[0]
                return True, f"Connected to {db_name} ({self.server})"
        except Exception as e:
            return False, self.clean_error(e)

    @staticmethod
    def clean_error(err):
        msg = str(err)
        match = re.search(r"\[SQL Server\](.+?)(?:\(\d+\)|$)", msg, re.DOTALL)
        if match:
            cleaned = match.group(1).strip()
            constraint_map = {
                "CK_Donor_Age": "Donor must be at least 18 years old.",
                "CK_Donor_Phone_Fmt": "Phone number must be 11 Egyptian digits starting with 010, 011, 012, or 015.",
                "CK_Patient_Phone_Fmt": "Phone number must be 11 Egyptian digits starting with 010, 011, 012, or 015.",
                "UQ_Donor_Phone_Num": "This phone number is already registered to another donor.",
                "UQ_Patient_Phone_Num": "This phone number is already registered to another patient.",
                "CK_Donation_Qty": "Donation quantity must be between 200 and 500 ml.",
                "CK_Donation_Date": "Donation date cannot be in the future.",
                "CK_Patient_DOB": "Date of birth cannot be in the future.",
                "CK_Dispensing_Qty": "Dispensing quantity must be greater than 0.",
                "CK_Dispensing_Date": "Transaction date cannot be in the future.",
                "FK_Donation_Donor": "Cannot delete this donor because they have existing donation history.",
                "FK_Dispensing_Patient": "Cannot delete this patient because they have existing dispensing history.",
                "PK_Donor": "A donor with this Donor ID already exists.",
                "PK_Patient": "A patient with this Patient ID already exists.",
                "PK_Donation": "A donation with this Donation ID already exists.",
                "PK_Dispensing": "A transaction with this Transaction ID already exists.",
            }
            for key, friendly in constraint_map.items():
                if key in cleaned:
                    return friendly
            return cleaned
        return msg

    @staticmethod
    def parse_phones(phones_str):
        if not phones_str or not phones_str.strip():
            return []
        raw_list = [p.strip() for p in phones_str.split(",") if p.strip()]
        seen = set()
        unique = []
        for p in raw_list:
            if p not in seen:
                seen.add(p)
                unique.append(p)
        return unique

    def get_next_id(self, table_name, id_column):
        allowed = {
            ("Donor", "Donor_ID"),
            ("Patient", "Patient_ID"),
            ("Donation", "Donation_ID"),
            ("Dispensing", "Transaction_ID"),
        }
        if (table_name, id_column) not in allowed:
            raise ValueError("Invalid table or column name.")
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(f"SELECT ISNULL(MAX({id_column}), 0) + 1 FROM dbo.{table_name}")
            return int(cur.fetchone()[0])

    # =========================================================================
    # DASHBOARD
    # =========================================================================
    def get_dashboard_summary(self):
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute("SELECT COUNT(*) FROM dbo.Donor")
            total_donors = cur.fetchone()[0]

            cur.execute("SELECT COUNT(*) FROM dbo.Patient")
            total_patients = cur.fetchone()[0]

            cur.execute("SELECT ISNULL(SUM(Quantity_ml), 0) FROM dbo.Inventory")
            total_stock_ml = cur.fetchone()[0]

            cur.execute("SELECT COUNT(*) FROM dbo.Inventory WHERE Quantity_ml < 500")
            low_stock_count = cur.fetchone()[0]

            cur.execute("SELECT COUNT(*) FROM dbo.Donation")
            total_donations = cur.fetchone()[0]

            cur.execute("SELECT COUNT(*) FROM dbo.Dispensing")
            total_dispensing = cur.fetchone()[0]

            return {
                "total_donors": total_donors,
                "total_patients": total_patients,
                "total_stock_ml": total_stock_ml,
                "low_stock_count": low_stock_count,
                "total_donations": total_donations,
                "total_dispensing": total_dispensing,
            }

    def get_recent_donations(self, limit=5):
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(
                f"""
                SELECT TOP ({int(limit)})
                       dn.Donation_ID,
                       d.First_Name + N' ' + d.Last_Name AS Donor_Name,
                       dn.Blood_Group,
                       dn.Quantity_ml,
                       CONVERT(VARCHAR(10), dn.Donation_Date, 23) AS Donation_Date
                FROM dbo.Donation dn
                JOIN dbo.Donor d ON d.Donor_ID = dn.Donor_ID
                ORDER BY dn.Donation_Date DESC, dn.Donation_ID DESC
                """
            )
            return [tuple(row) for row in cur.fetchall()]

    def get_recent_dispensing(self, limit=5):
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(
                f"""
                SELECT TOP ({int(limit)})
                       ds.Transaction_ID,
                       p.First_Name + N' ' + p.Last_Name AS Patient_Name,
                       ds.Requested_Blood_Group,
                       ds.Quantity_Issued,
                       CONVERT(VARCHAR(10), ds.Transaction_Date, 23) AS Transaction_Date
                FROM dbo.Dispensing ds
                JOIN dbo.Patient p ON p.Patient_ID = ds.Patient_ID
                ORDER BY ds.Transaction_Date DESC, ds.Transaction_ID DESC
                """
            )
            return [tuple(row) for row in cur.fetchall()]

    # =========================================================================
    # DONORS CRUD
    # =========================================================================
    def get_donors(self, search_text="", blood_group="All"):
        query = """
            SELECT d.Donor_ID,
                   d.First_Name,
                   d.Last_Name,
                   d.Gender,
                   CONVERT(VARCHAR(10), d.Date_Of_Birth, 23) AS Date_Of_Birth,
                   DATEDIFF(YEAR, d.Date_Of_Birth, GETDATE()) -
                       CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, d.Date_Of_Birth, GETDATE()), d.Date_Of_Birth) > GETDATE()
                            THEN 1 ELSE 0 END AS Age,
                   d.Blood_Group,
                   ISNULL(STRING_AGG(p.Phone_Number, ', '), '') AS Phone_Numbers
            FROM dbo.Donor d
            LEFT JOIN dbo.Donor_Phone p ON p.Donor_ID = d.Donor_ID
            WHERE 1 = 1
        """
        params = []
        if blood_group and blood_group != "All":
            query += " AND d.Blood_Group = ?"
            params.append(blood_group)
        if search_text and search_text.strip():
            like = f"%{search_text.strip()}%"
            query += """
                AND (
                    CAST(d.Donor_ID AS VARCHAR(20)) LIKE ?
                    OR d.First_Name LIKE ?
                    OR d.Last_Name LIKE ?
                    OR (d.First_Name + N' ' + d.Last_Name) LIKE ?
                )
            """
            params.extend([like, like, like, like])

        query += """
            GROUP BY d.Donor_ID, d.First_Name, d.Last_Name, d.Gender, d.Date_Of_Birth, d.Blood_Group
            ORDER BY d.Donor_ID
        """
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(query, params)
            return [tuple(row) for row in cur.fetchall()]

    def add_donor(self, donor_id, first_name, last_name, gender, dob, blood_group, phones_str):
        phones = self.parse_phones(phones_str)
        conn = self.get_connection()
        try:
            conn.autocommit = False
            cur = conn.cursor()
            cur.execute(
                """
                INSERT INTO dbo.Donor (Donor_ID, First_Name, Last_Name, Gender, Date_Of_Birth, Blood_Group)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                (int(donor_id), first_name.strip(), last_name.strip(), gender, dob.strip(), blood_group),
            )
            for phone in phones:
                cur.execute(
                    "INSERT INTO dbo.Donor_Phone (Donor_ID, Phone_Number) VALUES (?, ?)",
                    (int(donor_id), phone),
                )
            conn.commit()
        except Exception as e:
            conn.rollback()
            raise RuntimeError(self.clean_error(e)) from e
        finally:
            conn.close()

    def update_donor(self, donor_id, first_name, last_name, gender, dob, blood_group, phones_str):
        phones = self.parse_phones(phones_str)
        conn = self.get_connection()
        try:
            conn.autocommit = False
            cur = conn.cursor()
            cur.execute(
                """
                UPDATE dbo.Donor
                SET First_Name = ?, Last_Name = ?, Gender = ?, Date_Of_Birth = ?, Blood_Group = ?
                WHERE Donor_ID = ?
                """,
                (first_name.strip(), last_name.strip(), gender, dob.strip(), blood_group, int(donor_id)),
            )
            if cur.rowcount == 0:
                raise RuntimeError(f"Donor ID {donor_id} not found.")

            cur.execute("DELETE FROM dbo.Donor_Phone WHERE Donor_ID = ?", (int(donor_id),))
            for phone in phones:
                cur.execute(
                    "INSERT INTO dbo.Donor_Phone (Donor_ID, Phone_Number) VALUES (?, ?)",
                    (int(donor_id), phone),
                )
            conn.commit()
        except Exception as e:
            conn.rollback()
            raise RuntimeError(self.clean_error(e)) from e
        finally:
            conn.close()

    def delete_donor(self, donor_id):
        conn = self.get_connection()
        try:
            cur = conn.cursor()
            cur.execute("DELETE FROM dbo.Donor WHERE Donor_ID = ?", (int(donor_id),))
            if cur.rowcount == 0:
                raise RuntimeError(f"Donor ID {donor_id} not found.")
            conn.commit()
        except Exception as e:
            conn.rollback()
            raise RuntimeError(self.clean_error(e)) from e
        finally:
            conn.close()

    # =========================================================================
    # PATIENTS CRUD
    # =========================================================================
    def get_patients(self, search_text="", blood_group="All"):
        query = """
            SELECT p.Patient_ID,
                   p.First_Name,
                   p.Last_Name,
                   p.Gender,
                   CONVERT(VARCHAR(10), p.Date_Of_Birth, 23) AS Date_Of_Birth,
                   DATEDIFF(YEAR, p.Date_Of_Birth, GETDATE()) -
                       CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, p.Date_Of_Birth, GETDATE()), p.Date_Of_Birth) > GETDATE()
                            THEN 1 ELSE 0 END AS Age,
                   p.Needed_Blood_Group,
                   ISNULL(STRING_AGG(pp.Phone_Number, ', '), '') AS Phone_Numbers
            FROM dbo.Patient p
            LEFT JOIN dbo.Patient_Phone pp ON pp.Patient_ID = p.Patient_ID
            WHERE 1 = 1
        """
        params = []
        if blood_group and blood_group != "All":
            query += " AND p.Needed_Blood_Group = ?"
            params.append(blood_group)
        if search_text and search_text.strip():
            like = f"%{search_text.strip()}%"
            query += """
                AND (
                    CAST(p.Patient_ID AS VARCHAR(20)) LIKE ?
                    OR p.First_Name LIKE ?
                    OR p.Last_Name LIKE ?
                    OR (p.First_Name + N' ' + p.Last_Name) LIKE ?
                )
            """
            params.extend([like, like, like, like])

        query += """
            GROUP BY p.Patient_ID, p.First_Name, p.Last_Name, p.Gender, p.Date_Of_Birth, p.Needed_Blood_Group
            ORDER BY p.Patient_ID
        """
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(query, params)
            return [tuple(row) for row in cur.fetchall()]

    def add_patient(self, patient_id, first_name, last_name, gender, dob, needed_bg, phones_str):
        phones = self.parse_phones(phones_str)
        conn = self.get_connection()
        try:
            conn.autocommit = False
            cur = conn.cursor()
            cur.execute(
                """
                INSERT INTO dbo.Patient (Patient_ID, First_Name, Last_Name, Gender, Date_Of_Birth, Needed_Blood_Group)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                (int(patient_id), first_name.strip(), last_name.strip(), gender, dob.strip(), needed_bg),
            )
            for phone in phones:
                cur.execute(
                    "INSERT INTO dbo.Patient_Phone (Patient_ID, Phone_Number) VALUES (?, ?)",
                    (int(patient_id), phone),
                )
            conn.commit()
        except Exception as e:
            conn.rollback()
            raise RuntimeError(self.clean_error(e)) from e
        finally:
            conn.close()

    def update_patient(self, patient_id, first_name, last_name, gender, dob, needed_bg, phones_str):
        phones = self.parse_phones(phones_str)
        conn = self.get_connection()
        try:
            conn.autocommit = False
            cur = conn.cursor()
            cur.execute(
                """
                UPDATE dbo.Patient
                SET First_Name = ?, Last_Name = ?, Gender = ?, Date_Of_Birth = ?, Needed_Blood_Group = ?
                WHERE Patient_ID = ?
                """,
                (first_name.strip(), last_name.strip(), gender, dob.strip(), needed_bg, int(patient_id)),
            )
            if cur.rowcount == 0:
                raise RuntimeError(f"Patient ID {patient_id} not found.")

            cur.execute("DELETE FROM dbo.Patient_Phone WHERE Patient_ID = ?", (int(patient_id),))
            for phone in phones:
                cur.execute(
                    "INSERT INTO dbo.Patient_Phone (Patient_ID, Phone_Number) VALUES (?, ?)",
                    (int(patient_id), phone),
                )
            conn.commit()
        except Exception as e:
            conn.rollback()
            raise RuntimeError(self.clean_error(e)) from e
        finally:
            conn.close()

    def delete_patient(self, patient_id):
        conn = self.get_connection()
        try:
            cur = conn.cursor()
            cur.execute("DELETE FROM dbo.Patient WHERE Patient_ID = ?", (int(patient_id),))
            if cur.rowcount == 0:
                raise RuntimeError(f"Patient ID {patient_id} not found.")
            conn.commit()
        except Exception as e:
            conn.rollback()
            raise RuntimeError(self.clean_error(e)) from e
        finally:
            conn.close()

    # =========================================================================
    # DONATIONS (ATOMIC STORED PROCEDURE)
    # =========================================================================
    def get_donations(self, blood_group="All", donor_id=None):
        query = """
            SELECT dn.Donation_ID,
                   dn.Donor_ID,
                   d.First_Name + N' ' + d.Last_Name AS Donor_Name,
                   dn.Blood_Group,
                   dn.Quantity_ml,
                   CONVERT(VARCHAR(10), dn.Donation_Date, 23) AS Donation_Date
            FROM dbo.Donation dn
            JOIN dbo.Donor d ON d.Donor_ID = dn.Donor_ID
            WHERE 1 = 1
        """
        params = []
        if blood_group and blood_group != "All":
            query += " AND dn.Blood_Group = ?"
            params.append(blood_group)
        if donor_id is not None:
            query += " AND dn.Donor_ID = ?"
            params.append(int(donor_id))

        query += " ORDER BY dn.Donation_Date DESC, dn.Donation_ID DESC"
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(query, params)
            return [tuple(row) for row in cur.fetchall()]

    def add_donation(self, donation_id, donor_id, quantity_ml, donation_date=None):
        conn = self.get_connection()
        try:
            cur = conn.cursor()
            date_val = donation_date.strip() if donation_date and donation_date.strip() else None
            cur.execute(
                "EXEC dbo.sp_AddDonation @Donation_ID = ?, @Donor_ID = ?, @Quantity_ml = ?, @Donation_Date = ?",
                (int(donation_id), int(donor_id), int(quantity_ml), date_val),
            )
            conn.commit()
        except Exception as e:
            conn.rollback()
            raise RuntimeError(self.clean_error(e)) from e
        finally:
            conn.close()

    # =========================================================================
    # INVENTORY
    # =========================================================================
    def get_inventory(self):
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(
                """
                SELECT Blood_Group, Quantity_ml
                FROM dbo.Inventory
                ORDER BY
                    CASE Blood_Group
                        WHEN 'A+' THEN 1 WHEN 'A-' THEN 2
                        WHEN 'B+' THEN 3 WHEN 'B-' THEN 4
                        WHEN 'AB+' THEN 5 WHEN 'AB-' THEN 6
                        WHEN 'O+' THEN 7 WHEN 'O-' THEN 8
                        ELSE 9
                    END
                """
            )
            return [tuple(row) for row in cur.fetchall()]

    def get_blood_group_stock(self, blood_group):
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute("SELECT Quantity_ml FROM dbo.Inventory WHERE Blood_Group = ?", (blood_group,))
            row = cur.fetchone()
            return int(row[0]) if row else 0

    # =========================================================================
    # DISPENSING (ATOMIC STORED PROCEDURE)
    # =========================================================================
    def get_dispensing(self, blood_group="All", patient_id=None):
        query = """
            SELECT ds.Transaction_ID,
                   CONVERT(VARCHAR(10), ds.Transaction_Date, 23) AS Transaction_Date,
                   ds.Patient_ID,
                   p.First_Name + N' ' + p.Last_Name AS Patient_Name,
                   ds.Requested_Blood_Group,
                   ds.Quantity_Issued,
                   i.Quantity_ml AS Current_Stock_ml
            FROM dbo.Dispensing ds
            JOIN dbo.Patient p ON p.Patient_ID = ds.Patient_ID
            JOIN dbo.Inventory i ON i.Blood_Group = ds.Requested_Blood_Group
            WHERE 1 = 1
        """
        params = []
        if blood_group and blood_group != "All":
            query += " AND ds.Requested_Blood_Group = ?"
            params.append(blood_group)
        if patient_id is not None:
            query += " AND ds.Patient_ID = ?"
            params.append(int(patient_id))

        query += " ORDER BY ds.Transaction_Date DESC, ds.Transaction_ID DESC"
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(query, params)
            return [tuple(row) for row in cur.fetchall()]

    def add_dispensing(self, transaction_id, patient_id, requested_bg, quantity_issued, transaction_date=None):
        conn = self.get_connection()
        try:
            cur = conn.cursor()
            date_val = transaction_date.strip() if transaction_date and transaction_date.strip() else None
            cur.execute(
                """
                EXEC dbo.sp_AddDispensing
                    @Transaction_ID = ?,
                    @Patient_ID = ?,
                    @Requested_Blood_Group = ?,
                    @Quantity_Issued = ?,
                    @Transaction_Date = ?
                """,
                (int(transaction_id), int(patient_id), requested_bg, int(quantity_issued), date_val),
            )
            conn.commit()
        except Exception as e:
            conn.rollback()
            raise RuntimeError(self.clean_error(e)) from e
        finally:
            conn.close()

    # =========================================================================
    # REPORTS
    # =========================================================================
    def get_reconciliation_report(self):
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(
                """
                WITH Donated AS (
                    SELECT Blood_Group, SUM(Quantity_ml) AS Total_Donated_ml
                    FROM dbo.Donation
                    GROUP BY Blood_Group
                ),
                Issued AS (
                    SELECT Requested_Blood_Group AS Blood_Group, SUM(Quantity_Issued) AS Total_Issued_ml
                    FROM dbo.Dispensing
                    GROUP BY Requested_Blood_Group
                )
                SELECT i.Blood_Group,
                       COALESCE(dn.Total_Donated_ml, 0) AS Total_Donated_ml,
                       COALESCE(iss.Total_Issued_ml, 0) AS Total_Issued_ml,
                       i.Quantity_ml AS Current_Inventory_ml,
                       CASE WHEN COALESCE(dn.Total_Donated_ml, 0) - COALESCE(iss.Total_Issued_ml, 0) = i.Quantity_ml
                            THEN 'Balanced' ELSE 'Mismatch' END AS Audit_Status
                FROM dbo.Inventory i
                LEFT JOIN Donated dn  ON dn.Blood_Group  = i.Blood_Group
                LEFT JOIN Issued  iss ON iss.Blood_Group = i.Blood_Group
                ORDER BY i.Blood_Group
                """
            )
            return [tuple(row) for row in cur.fetchall()]

    def get_low_stock_report(self, threshold=500):
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(
                """
                SELECT Blood_Group,
                       Quantity_ml AS Available_ml,
                       (? - Quantity_ml) AS Deficit_ml,
                       CASE WHEN Quantity_ml = 0 THEN 'OUT OF STOCK'
                            WHEN Quantity_ml < 300 THEN 'CRITICAL'
                            ELSE 'LOW' END AS Alert_Level
                FROM dbo.Inventory
                WHERE Quantity_ml < ?
                ORDER BY Quantity_ml ASC
                """,
                (int(threshold), int(threshold)),
            )
            return [tuple(row) for row in cur.fetchall()]

    def get_donor_activity_report(self):
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(
                """
                SELECT d.Donor_ID,
                       d.First_Name + N' ' + d.Last_Name AS Donor_Name,
                       d.Blood_Group,
                       COUNT(dn.Donation_ID) AS Donations_Count,
                       ISNULL(SUM(dn.Quantity_ml), 0) AS Total_Donated_ml
                FROM dbo.Donor d
                LEFT JOIN dbo.Donation dn ON dn.Donor_ID = d.Donor_ID
                GROUP BY d.Donor_ID, d.First_Name, d.Last_Name, d.Blood_Group
                ORDER BY Donations_Count DESC, Total_Donated_ml DESC
                """
            )
            return [tuple(row) for row in cur.fetchall()]

    def get_patient_dispensing_report(self):
        with self.get_connection() as conn:
            cur = conn.cursor()
            cur.execute(
                """
                SELECT p.Patient_ID,
                       p.First_Name + N' ' + p.Last_Name AS Patient_Name,
                       p.Needed_Blood_Group,
                       COUNT(ds.Transaction_ID) AS Transactions_Count,
                       ISNULL(SUM(ds.Quantity_Issued), 0) AS Total_Received_ml
                FROM dbo.Patient p
                LEFT JOIN dbo.Dispensing ds ON ds.Patient_ID = p.Patient_ID
                GROUP BY p.Patient_ID, p.First_Name, p.Last_Name, p.Needed_Blood_Group
                ORDER BY Transactions_Count DESC, Total_Received_ml DESC
                """
            )
            return [tuple(row) for row in cur.fetchall()]
