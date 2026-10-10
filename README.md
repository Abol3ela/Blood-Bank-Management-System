# 📚 Library Management System (LMS)

A comprehensive Library Management System built with **Python** and **MS SQL Server** to manage books, members, and borrowing processes efficiently.

## 🚀 Features
*   **Manage Books:** Add, update, delete, and search for books.
*   **Manage Members:** Register and track library members.
*   **Borrowing System:** Track borrowed and returned books with dates.
*   **User-friendly Interface:** Simple and interactive GUI built with Tkinter.

## 🛠️ Technologies Used
*   **Programming Language:** Python 3
*   **GUI Framework:** Tkinter
*   **Database:** Microsoft SQL Server
*   **Database Connector:** `pyodbc`

## 📂 Project Structure
The repository is organized into three main directories to keep the workflow clean and collaborative:

*   `Database_and_Design/`: Contains the Entity-Relationship Diagrams (ERD) and SQL script files for database creation.
*   `GUI_and_Integration/`: Contains all Python scripts, including the user interface (`GUI.py`) and database connection logic (`Integration.py`).
*   `Documentation/`: Contains the final project reports and PDF documents.

## 👥 Team Members & Roles
This project is developed collaboratively by our awesome team:

*   **Abu-el-Ela & Ahmed (Integration)**
*   **Pavly (GUI Development)**
*   **Amira (Team Leader) & Basmala (Database & SQL)**
*   **Ehab & Aya (ERD & System Design)**
*   **Estabraq (Documentation & Reporting)**

## ⚙️ How to Run the Project
1.  **Clone the repository:**
    ```bash
    git clone [https://github.com/Abol3ela/Library-Management-System.git](https://github.com/YourUsername/Library-Management-System.git)
    ```
2.  **Setup the Database:**
    *   Open Microsoft SQL Server Management Studio (SSMS).
    *   Execute the SQL scripts found in `Database_and_Design/SQL/` to create the database and tables.
3.  **Install Requirements:**
    *   Make sure Python is installed.
    *   Install the required ODBC driver library:
    ```bash
    pip install pyodbc
    ```
4.  **Run the Application:**
    *   Navigate to the `GUI_and_Integration` folder and run the main Python file.
