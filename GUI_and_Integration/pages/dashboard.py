from tkinter import messagebox
import customtkinter as ctk
from pages.ui_helpers import (
    COLORS,
    DataTable,
    create_card,
    create_kpi_card,
    create_page_header,
    stock_status,
)


class DashboardPage(ctk.CTkFrame):
    def __init__(self, master, backend=None):
        super().__init__(master, fg_color="transparent")
        self.backend = backend
        self.pack(fill="both", expand=True, padx=25, pady=20)

        create_page_header(
            self,
            title="Dashboard Overview",
            subtitle="Live summary of donors, patients, blood stock levels, and recent transactions",
            action_text="Refresh Data",
            action_cmd=self.load_data,
        )

        # KPI Cards Row
        self.kpi_frame = ctk.CTkFrame(self, fg_color="transparent")
        self.kpi_frame.pack(fill="x", pady=(0, 18))
        for i in range(4):
            self.kpi_frame.grid_columnconfigure(i, weight=1, uniform="kpi")

        _, self.lbl_donors = self._add_kpi(0, "TOTAL DONORS", "0", COLORS["blue"], "Registered blood donors")
        _, self.lbl_patients = self._add_kpi(1, "TOTAL PATIENTS", "0", COLORS["navy"], "Registered recipients")
        _, self.lbl_stock = self._add_kpi(2, "TOTAL STOCK", "0 ml", COLORS["green"], "Across all 8 blood groups")
        _, self.lbl_low = self._add_kpi(3, "LOW STOCK ALERTS", "0", COLORS["red"], "Groups below 500 ml")

        # Blood Stock Grid Card
        self.inv_card = create_card(self, title="Blood Inventory Status (ml)")
        self.inv_card.pack(fill="x", pady=(0, 18))

        self.inv_grid = ctk.CTkFrame(self.inv_card, fg_color="transparent")
        self.inv_grid.pack(fill="x", padx=16, pady=(4, 16))
        for c in range(4):
            self.inv_grid.grid_columnconfigure(c, weight=1, uniform="bg")

        # Recent Activity Split Row
        activity_frame = ctk.CTkFrame(self, fg_color="transparent")
        activity_frame.pack(fill="both", expand=True)
        activity_frame.grid_columnconfigure(0, weight=1, uniform="act")
        activity_frame.grid_columnconfigure(1, weight=1, uniform="act")

        # Recent Donations
        don_card = create_card(activity_frame, title="Latest Donations")
        don_card.grid(row=0, column=0, sticky="nsew", padx=(0, 8))
        self.recent_donations_table = DataTable(
            don_card,
            columns=("id", "donor", "bg", "qty", "date"),
            headings=("ID", "Donor", "Group", "Qty (ml)", "Date"),
            col_widths=(50, 150, 65, 80, 95),
            height=6,
        )
        self.recent_donations_table.pack(fill="both", expand=True, padx=14, pady=(0, 14))

        # Recent Dispensing
        disp_card = create_card(activity_frame, title="Latest Dispensing Transactions")
        disp_card.grid(row=0, column=1, sticky="nsew", padx=(8, 0))
        self.recent_dispensing_table = DataTable(
            disp_card,
            columns=("id", "patient", "bg", "qty", "date"),
            headings=("ID", "Patient", "Group", "Issued (ml)", "Date"),
            col_widths=(50, 150, 65, 85, 95),
            height=6,
        )
        self.recent_dispensing_table.pack(fill="both", expand=True, padx=14, pady=(0, 14))

        self.load_data()

    def _add_kpi(self, col, title, val, color, sub):
        card, lbl = create_kpi_card(self.kpi_frame, title, val, accent_color=color, subtext=sub)
        padx = (0, 8) if col == 0 else ((8, 0) if col == 3 else (8, 8))
        card.grid(row=0, column=col, sticky="nsew", padx=padx)
        return card, lbl

    def load_data(self):
        if self.backend is None:
            return
        try:
            summary = self.backend.get_dashboard_summary()
            self.lbl_donors.configure(text=str(summary["total_donors"]))
            self.lbl_patients.configure(text=str(summary["total_patients"]))
            self.lbl_stock.configure(text=f"{summary['total_stock_ml']:,} ml")
            self.lbl_low.configure(text=str(summary["low_stock_count"]))

            for w in self.inv_grid.winfo_children():
                w.destroy()

            inventory = self.backend.get_inventory()
            for idx, (bg, qty) in enumerate(inventory):
                r, c = divmod(idx, 4)
                status_text, fg_col, badge_bg = stock_status(qty)

                box = ctk.CTkFrame(
                    self.inv_grid,
                    fg_color="#F8FAFC",
                    corner_radius=10,
                    border_width=1,
                    border_color=COLORS["border"],
                )
                box.grid(row=r, column=c, sticky="nsew", padx=6, pady=6)

                top = ctk.CTkFrame(box, fg_color="transparent")
                top.pack(fill="x", padx=12, pady=(10, 4))

                ctk.CTkLabel(
                    top,
                    text=bg,
                    font=("Arial", 20, "bold"),
                    text_color=COLORS["red"],
                ).pack(side="left")

                badge = ctk.CTkLabel(
                    top,
                    text=status_text,
                    font=("Arial", 10, "bold"),
                    text_color=fg_col,
                    fg_color=badge_bg,
                    corner_radius=6,
                    padx=8,
                    pady=2,
                )
                badge.pack(side="right")

                ctk.CTkLabel(
                    box,
                    text=f"{qty:,} ml",
                    font=("Arial", 15, "bold"),
                    text_color=COLORS["text"],
                    anchor="w",
                ).pack(fill="x", padx=12, pady=(0, 6))

                bar = ctk.CTkProgressBar(box, height=7, progress_color=fg_col, fg_color="#E2E8F0")
                bar.pack(fill="x", padx=12, pady=(0, 12))
                bar.set(min(qty / 1500.0, 1.0))

            self.recent_donations_table.set_rows(self.backend.get_recent_donations(5))
            self.recent_dispensing_table.set_rows(self.backend.get_recent_dispensing(5))
        except Exception as e:
            messagebox.showerror("Database Error", f"Could not load dashboard data:\n{e}")
