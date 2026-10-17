# Blood Bank Management System

## 1. Project Overview
The Blood Bank Management System is a database-driven mini-project designed to simplify the basic operations of a blood bank. It provides a centralized system for managing blood donors, monitoring available blood stock by blood group, and recording blood issuance to patients or hospitals.

## 2. Project Objectives
* Replace manual, paper-based records with a digital database.
* Maintain organized records of blood donors and their blood groups.
* Track available blood stock by blood group.
* Record blood issuance and update inventory automatically.
* Prevent issuing more blood units than are currently available.

## 3. Key Features (Scope of Work)
The system focuses on essential CRUD (Create, Read, Update, Delete) operations and basic inventory transactions:
* **Donor Management:** Register new donors, view donor records, update donor information, and delete records when appropriate.
* **Inventory Management:** View and manage the available quantity of blood units by blood group (A+, A-, B+, B-, AB+, AB-, O+, and O-).
* **Blood Issuing (Transactions):** Record blood units issued to patients or hospitals, check that the requested quantity is available, and automatically update the inventory after a successful issuance.
* **Basic Search:** Search donor records and filter inventory by blood group.

## 4. Technology Stack
* **Programming Language:** Python 3
* **Graphical User Interface (GUI):** Tkinter
* **Database Management System:** Microsoft SQL Server
* **Database Connectivity:** pyodbc

## 5. Expected Outcome
A simple desktop application that stores donor information, displays blood stock by blood group, and records blood issuance while keeping inventory quantities updated and preventing stock from becoming negative.
