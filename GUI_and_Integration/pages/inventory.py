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


class InventoryPage(ctk.CTkFrame):
    def __init__(self, master, backend=None):
        super().__init__(master, fg_color="transparent")
        self.backend = backend
        self.pack(fill="both", expand=True, padx=25, pady=20)

        create_page_header(
            self,
            title="Blood Inventory",
            subtitle="Real-time stock levels managed automatically by Donation and Dispensing transactions",
            action_text="Refresh Stock",
            action_cmd=self.load_inventory,
        )

        # Top Summary Row
        kpi_row = ctk.CTkFrame(self, fg_color="transparent")
        kpi_row.pack(fill="x", pady=(0, 16))
        for i in range(3):
            kpi_row.grid_columnconfigure(i, weight=1, uniform="inv_kpi")

        c1, self.lbl_total = create_kpi_card(kpi_row, "TOTAL AVAILABLE STOCK", "0 ml", COLORS["green"], "Combined volume")
        c1.grid(row=0, column=0, sticky="nsew", padx=(0, 8))

        c2, self.lbl_bags = create_kpi_card(kpi_row, "ESTIMATED UNITS (~450 ml)", "0 bags", COLORS["blue"], "Approximate standard bags")
        c2.grid(row=0, column=1, sticky="nsew", padx=8)

        c3, self.lbl_alerts = create_kpi_card(kpi_row, "GROUPS BELOW 500 ml", "0", COLORS["red"], "Require urgent donations")
        c3.grid(row=0, column=2, sticky="nsew", padx=(8, 0))

        # Visual Cards Grid
        grid_card = create_card(self, title="Stock by Blood Group")
        grid_card.pack(fill="x", pady=(0, 16))

        self.cards_grid = ctk.CTkFrame(grid_card, fg_color="transparent")
        self.cards_grid.pack(fill="x", padx=16, pady=(4, 16))
        for c in range(4):
            self.cards_grid.grid_columnconfigure(c, weight=1, uniform="inv_card")

        # Detailed Table Card
        table_card = create_card(self, title="Inventory Breakdown Table")
        table_card.pack(fill="both", expand=True)

        self.table = DataTable(
            table_card,
            columns=("bg", "qty", "bags", "status"),
            headings=("Blood Group", "Available Quantity (ml)", "Approx. Bags (450 ml)", "Stock Status"),
            col_widths=(150, 200, 180, 160),
            height=9,
        )
        self.table.pack(fill="both", expand=True, padx=16, pady=(0, 12))

        ctk.CTkLabel(
            table_card,
            text="Note: Inventory quantities cannot be edited manually to preserve audit integrity. Use Donations or Dispensing pages.",
            font=("Arial", 11, "italic"),
            text_color=COLORS["muted"],
            anchor="w",
        ).pack(fill="x", padx=18, pady=(0, 14))

        self.load_inventory()

    def load_inventory(self):
        if self.backend is None:
            return
        try:
            rows = self.backend.get_inventory()
            total_ml = sum(q for _, q in rows)
            low_count = sum(1 for _, q in rows if q < 500)

            self.lbl_total.configure(text=f"{total_ml:,} ml")
            self.lbl_bags.configure(text=f"{total_ml / 450:.1f} bags")
            self.lbl_alerts.configure(text=str(low_count))

            for w in self.cards_grid.winfo_children():
                w.destroy()

            table_rows = []
            for idx, (bg, qty) in enumerate(rows):
                r, c = divmod(idx, 4)
                status_text, fg_col, badge_bg = stock_status(qty)
                table_rows.append((bg, f"{qty:,}", f"{qty / 450:.2f}", status_text))

                box = ctk.CTkFrame(
                    self.cards_grid,
                    fg_color="#F8FAFC",
                    corner_radius=10,
                    border_width=1,
                    border_color=COLORS["border"],
                )
                box.grid(row=r, column=c, sticky="nsew", padx=6, pady=6)

                top = ctk.CTkFrame(box, fg_color="transparent")
                top.pack(fill="x", padx=12, pady=(10, 4))

                ctk.CTkLabel(top, text=bg, font=("Arial", 22, "bold"), text_color=COLORS["red"]).pack(side="left")
                ctk.CTkLabel(
                    top, text=status_text, font=("Arial", 10, "bold"),
                    text_color=fg_col, fg_color=badge_bg, corner_radius=6, padx=8, pady=2,
                ).pack(side="right")

                ctk.CTkLabel(
                    box, text=f"{qty:,} ml", font=("Arial", 17, "bold"), text_color=COLORS["text"], anchor="w"
                ).pack(fill="x", padx=12)

                ctk.CTkLabel(
                    box, text=f"~ {qty / 450:.1f} standard bags", font=("Arial", 11), text_color=COLORS["muted"], anchor="w"
                ).pack(fill="x", padx=12, pady=(0, 6))

                bar = ctk.CTkProgressBar(box, height=8, progress_color=fg_col, fg_color="#E2E8F0")
                bar.pack(fill="x", padx=12, pady=(0, 12))
                bar.set(min(qty / 1500.0, 1.0))

            self.table.set_rows(table_rows)
        except Exception as e:
            messagebox.showerror("Database Error", str(e))
