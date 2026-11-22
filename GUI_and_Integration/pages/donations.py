from datetime import date
from tkinter import messagebox
import customtkinter as ctk
from pages.ui_helpers import (
    BLOOD_GROUPS,
    COLORS,
    DataTable,
    create_card,
    create_page_header,
)


class DonationsPage(ctk.CTkFrame):
    def __init__(self, master, backend=None):
        super().__init__(master, fg_color="transparent")
        self.backend = backend
        self.donor_map = {}
        self.pack(fill="both", expand=True, padx=25, pady=20)

        create_page_header(
            self,
            title="Blood Donations",
            subtitle="Record new donations using atomic SQL transactions (dbo.sp_AddDonation) that update Inventory automatically",
        )

        # Record Donation Card
        form_card = create_card(self, title="Record New Donation")
        form_card.pack(fill="x", pady=(0, 16))

        grid = ctk.CTkFrame(form_card, fg_color="transparent")
        grid.pack(fill="x", padx=18, pady=(4, 12))
        for i in range(4):
            grid.grid_columnconfigure(i, weight=1)

        ctk.CTkLabel(grid, text="Donation ID *", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=0, column=0, sticky="w", padx=6, pady=(4, 2)
        )
        self.ent_id = ctk.CTkEntry(grid, height=34)
        self.ent_id.grid(row=1, column=0, sticky="ew", padx=6, pady=(0, 10))

        ctk.CTkLabel(grid, text="Select Donor *", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=0, column=1, sticky="w", padx=6, pady=(4, 2)
        )
        self.cmb_donor = ctk.CTkComboBox(grid, values=["No donors found"], state="readonly", height=34)
        self.cmb_donor.grid(row=1, column=1, sticky="ew", padx=6, pady=(0, 10))

        ctk.CTkLabel(grid, text="Quantity (200 - 500 ml) *", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=0, column=2, sticky="w", padx=6, pady=(4, 2)
        )
        self.ent_qty = ctk.CTkEntry(grid, height=34, placeholder_text="e.g. 450")
        self.ent_qty.insert(0, "450")
        self.ent_qty.grid(row=1, column=2, sticky="ew", padx=6, pady=(0, 10))

        ctk.CTkLabel(grid, text="Donation Date (YYYY-MM-DD)", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=0, column=3, sticky="w", padx=6, pady=(4, 2)
        )
        self.ent_date = ctk.CTkEntry(grid, height=34)
        self.ent_date.insert(0, date.today().isoformat())
        self.ent_date.grid(row=1, column=3, sticky="ew", padx=6, pady=(0, 10))

        btn_row = ctk.CTkFrame(form_card, fg_color="transparent")
        btn_row.pack(fill="x", padx=22, pady=(0, 16))

        ctk.CTkButton(
            btn_row, text="Record Donation & Update Inventory", width=260, height=38,
            fg_color=COLORS["green"], hover_color=COLORS["green_hover"],
            font=("Arial", 13, "bold"), command=self.record_donation,
        ).pack(side="left", padx=(0, 10))

        ctk.CTkButton(
            btn_row, text="Reset Form", width=110, height=38,
            fg_color=COLORS["gray_btn"], hover_color=COLORS["gray_hover"],
            font=("Arial", 13, "bold"), command=self.reset_form,
        ).pack(side="left")

        # Donation History Table Card
        table_card = create_card(self, title="Donation History")
        table_card.pack(fill="both", expand=True)

        filter_row = ctk.CTkFrame(table_card, fg_color="transparent")
        filter_row.pack(fill="x", padx=18, pady=(0, 10))

        ctk.CTkLabel(filter_row, text="Filter by Blood Group:", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).pack(
            side="left", padx=(0, 8)
        )
        self.cmb_filter_bg = ctk.CTkComboBox(
            filter_row, values=["All"] + BLOOD_GROUPS, width=120, height=34, state="readonly",
            command=lambda _v: self.load_donations(),
        )
        self.cmb_filter_bg.set("All")
        self.cmb_filter_bg.pack(side="left", padx=(0, 10))

        ctk.CTkButton(
            filter_row, text="Refresh", width=95, height=34,
            fg_color=COLORS["navy"], hover_color="#29456F", command=self.refresh_all,
        ).pack(side="left")

        self.table = DataTable(
            table_card,
            columns=("id", "donor_id", "donor_name", "bg", "qty", "date"),
            headings=("Donation ID", "Donor ID", "Donor Name", "Blood Group", "Quantity (ml)", "Donation Date"),
            col_widths=(95, 85, 200, 105, 115, 125),
            height=12,
        )
        self.table.pack(fill="both", expand=True, padx=16, pady=(0, 16))

        self.refresh_all()

    def refresh_all(self):
        self._load_donor_dropdown()
        self.load_donations()
        self._autofill_next_id()

    def _autofill_next_id(self):
        if self.backend is None:
            return
        try:
            next_id = self.backend.get_next_id("Donation", "Donation_ID")
            self.ent_id.delete(0, "end")
            self.ent_id.insert(0, str(next_id))
        except Exception:
            pass

    def _load_donor_dropdown(self):
        if self.backend is None:
            return
        try:
            donors = self.backend.get_donors()
            self.donor_map.clear()
            options = []
            for d in donors:
                donor_id, first, last, _g, _dob, _age, bg, _phones = d
                label = f"{donor_id} - {first} {last} ({bg})"
                self.donor_map[label] = (donor_id, bg)
                options.append(label)
            if options:
                self.cmb_donor.configure(values=options)
                self.cmb_donor.set(options[0])
            else:
                self.cmb_donor.configure(values=["No donors available"])
                self.cmb_donor.set("No donors available")
        except Exception as e:
            messagebox.showerror("Database Error", str(e))

    def load_donations(self):
        if self.backend is None:
            return
        try:
            rows = self.backend.get_donations(blood_group=self.cmb_filter_bg.get())
            self.table.set_rows(rows)
        except Exception as e:
            messagebox.showerror("Database Error", str(e))

    def record_donation(self):
        if self.backend is None:
            return
        donation_id = self.ent_id.get().strip()
        donor_label = self.cmb_donor.get()
        qty_str = self.ent_qty.get().strip()
        don_date = self.ent_date.get().strip()

        if not donation_id.isdigit():
            messagebox.showwarning("Validation", "Donation ID must be a valid integer.")
            return
        if donor_label not in self.donor_map:
            messagebox.showwarning("Validation", "Please select a valid donor.")
            return
        if not qty_str.isdigit():
            messagebox.showwarning("Validation", "Quantity (ml) must be a positive integer (200 - 500).")
            return

        donor_id, bg = self.donor_map[donor_label]
        try:
            self.backend.add_donation(int(donation_id), donor_id, int(qty_str), don_date)
            messagebox.showinfo(
                "Transaction Committed",
                f"Donation #{donation_id} saved!\nInventory for {bg} increased by +{qty_str} ml.",
            )
            self.load_donations()
            self.reset_form()
        except Exception as e:
            messagebox.showerror("Transaction Rolled Back", str(e))

    def reset_form(self):
        self.ent_qty.delete(0, "end")
        self.ent_qty.insert(0, "450")
        self.ent_date.delete(0, "end")
        self.ent_date.insert(0, date.today().isoformat())
        self._autofill_next_id()
