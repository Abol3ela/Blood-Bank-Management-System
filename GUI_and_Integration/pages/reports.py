import csv
from tkinter import filedialog, messagebox
import customtkinter as ctk
from pages.ui_helpers import (
    COLORS,
    DataTable,
    create_card,
    create_page_header,
)


class ReportsPage(ctk.CTkFrame):
    REPORTS = {
        "Reconciliation (Donated vs Issued vs Stock)": {
            "columns": ("bg", "donated", "issued", "current", "status"),
            "headings": ("Blood Group", "Total Donated (ml)", "Total Issued (ml)", "Current Inventory (ml)", "Audit Status"),
            "widths": (120, 150, 150, 165, 130),
            "method": "get_reconciliation_report",
        },
        "Low Stock Alerts (< 500 ml)": {
            "columns": ("bg", "avail", "deficit", "level"),
            "headings": ("Blood Group", "Available (ml)", "Deficit to 500 ml", "Alert Level"),
            "widths": (150, 160, 160, 160),
            "method": "get_low_stock_report",
        },
        "Donor Activity Summary": {
            "columns": ("id", "name", "bg", "count", "total"),
            "headings": ("Donor ID", "Donor Name", "Blood Group", "Donations Count", "Total Donated (ml)"),
            "widths": (90, 210, 110, 140, 160),
            "method": "get_donor_activity_report",
        },
        "Patient Dispensing Summary": {
            "columns": ("id", "name", "bg", "count", "total"),
            "headings": ("Patient ID", "Patient Name", "Needed Group", "Transactions Count", "Total Received (ml)"),
            "widths": (90, 210, 120, 150, 160),
            "method": "get_patient_dispensing_report",
        },
    }

    def __init__(self, master, backend=None):
        super().__init__(master, fg_color="transparent")
        self.backend = backend
        self.current_rows = []
        self.current_headings = []
        self.table = None
        self.pack(fill="both", expand=True, padx=25, pady=20)

        create_page_header(
            self,
            title="Analytical Reports & Audit",
            subtitle="Live SQL Server aggregate reports with one-click CSV export",
            action_text="Export to CSV",
            action_cmd=self.export_csv,
        )

        # Report Selector Card
        selector_card = create_card(self)
        selector_card.pack(fill="x", pady=(0, 16))

        controls = ctk.CTkFrame(selector_card, fg_color="transparent")
        controls.pack(fill="x", padx=18, pady=14)

        ctk.CTkLabel(
            controls, text="Select Report:", font=("Arial", 13, "bold"), text_color=COLORS["navy"]
        ).pack(side="left", padx=(0, 10))

        report_names = list(self.REPORTS.keys())
        self.cmb_report = ctk.CTkComboBox(
            controls,
            values=report_names,
            width=360,
            height=36,
            state="readonly",
            command=lambda _v: self.load_report(),
        )
        self.cmb_report.set(report_names[0])
        self.cmb_report.pack(side="left", padx=(0, 10))

        ctk.CTkButton(
            controls, text="Run Report", width=115, height=36,
            fg_color=COLORS["blue"], hover_color=COLORS["blue_hover"],
            font=("Arial", 13, "bold"), command=self.load_report,
        ).pack(side="left")

        # Report Table Container Card
        self.table_card = create_card(self, title="Report Output")
        self.table_card.pack(fill="both", expand=True)

        self.table_holder = ctk.CTkFrame(self.table_card, fg_color="transparent")
        self.table_holder.pack(fill="both", expand=True, padx=16, pady=(0, 12))

        self.lbl_count = ctk.CTkLabel(
            self.table_card, text="Rows: 0", font=("Arial", 12), text_color=COLORS["muted"], anchor="w"
        )
        self.lbl_count.pack(fill="x", padx=18, pady=(0, 14))

        self.load_report()

    def load_report(self):
        if self.backend is None:
            return
        report_name = self.cmb_report.get()
        cfg = self.REPORTS[report_name]

        for w in self.table_holder.winfo_children():
            w.destroy()

        self.table = DataTable(
            self.table_holder,
            columns=cfg["columns"],
            headings=cfg["headings"],
            col_widths=cfg["widths"],
            height=14,
        )
        self.table.pack(fill="both", expand=True)

        try:
            method = getattr(self.backend, cfg["method"])
            rows = method()
            self.current_rows = rows
            self.current_headings = cfg["headings"]
            self.table.set_rows(rows)
            self.lbl_count.configure(text=f"Report: {report_name}  |  Total Rows: {len(rows)}")
        except Exception as e:
            messagebox.showerror("Report Error", str(e))

    def export_csv(self):
        if not self.current_rows:
            messagebox.showinfo("Export CSV", "There are no rows to export.")
            return
        file_path = filedialog.asksaveasfilename(
            defaultextension=".csv",
            filetypes=[("CSV files", "*.csv")],
            title="Save Report as CSV",
        )
        if not file_path:
            return
        try:
            with open(file_path, "w", newline="", encoding="utf-8-sig") as f:
                writer = csv.writer(f)
                writer.writerow(self.current_headings)
                writer.writerows(self.current_rows)
            messagebox.showinfo("Export Complete", f"Report exported successfully to:\n{file_path}")
        except Exception as e:
            messagebox.showerror("Export Error", str(e))
