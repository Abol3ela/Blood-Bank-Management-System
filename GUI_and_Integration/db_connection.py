import pyodbc

def get_connection():
    try:
        
        conn = pyodbc.connect(
            'DRIVER={SQL Server};'
            'SERVER=YOUR_SERVER_NAME; '
            'DATABASE=BloodBankDB; '
            'Trusted_Connection=yes;'
        )
        print("Connected to Database Successfully!")
        return conn
    except pyodbc.Error as e:
        print("Error connecting to database:", e)
        return None


#get_connection()
