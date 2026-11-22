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


class DispensingPage(ctk.CTkFrame):
    def __init__(self, master, backend=None):
        super().__init__(master, fg_color="transparent")
        self.backend = backend
        self.patient_map = {}
        self.pack(fill="both", expand=True, padx=25, pady=20)

        create_page_header(
            self,
            title="Blood Dispensing",
            subtitle="Issue blood to patients via atomic SQL transactions (dbo.sp_AddDispensing) with blood-group & stock validation",
        )

        # Dispensing Form Card
        form_card = create_card(self, title="Issue Blood to Patient")
        form_card.pack(fill="x", pady=(0, 16))

        grid = ctk.CTkFrame(form_card, fg_color="transparent")
        grid.pack(fill="x", padx=18, pady=(4, 10))
        for i in range(5):
            grid.grid_columnconfigure(i, weight=1)

        ctk.CTkLabel(grid, text="Transaction ID *", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=0, column=0, sticky="w", padx=6, pady=(4, 2)
        )
        self.ent_id = ctk.CTkEntry(grid, height=34)
        self.ent_id.grid(row=1, column=0, sticky="ew", padx=6, pady=(0, 10))

        ctk.CTkLabel(grid, text="Select Patient *", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=0, column=1, columnspan=2, sticky="w", padx=6, pady=(4, 2)
        )
        self.cmb_patient = ctk.CTkComboBox(
            grid, values=["No patients found"], state="readonly", height=34,
            command=self.on_patient_change,
        )
        self.cmb_patient.grid(row=1, column=1, columnspan=2, sticky="ew", padx=6, pady=(0, 10))

        ctk.CTkLabel(grid, text="Requested Blood Group *", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=0, column=3, sticky="w", padx=6, pady=(4, 2)
        )
        self.cmb_bg = ctk.CTkComboBox(
            grid, values=BLOOD_GROUPS, state="readonly", height=34,
            command=lambda _v: self._update_stock_hint(),
        )
        self.cmb_bg.set("A+")
        self.cmb_bg.grid(row=1, column=3, sticky="ew", padx=6, pady=(0, 10))

        ctk.CTkLabel(grid, text="Quantity Issued (ml) *", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=0, column=4, sticky="w", padx=6, pady=(4, 2)
        )
        self.ent_qty = ctk.CTkEntry(grid, height=34, placeholder_text="e.g. 250")
        self.ent_qty.insert(0, "250")
        self.ent_qty.grid(row=1, column=4, sticky="ew", padx=6, pady=(0, 10))

        # Row 2: Date & Live Stock Indicator
        ctk.CTkLabel(grid, text="Transaction Date (YYYY-MM-DD)", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=2, column=0, sticky="w", padx=6, pady=(2, 2)
        )
        self.ent_date = ctk.CTkEntry(grid, height=34)
        self.ent_date.insert(0, date.today().isoformat())
        self.ent_date.grid(row=3, column=0, sticky="ew", padx=6, pady=(0, 10))

        self.lbl_stock_hint = ctk.CTkLabel(
            grid,
            text="Available Stock: -- ml",
            font=("Arial", 13, "bold"),
            text_color=COLORS["navy"],
            anchor="w",
        )
        self.lbl_stock_hint.grid(row=3, column=1, columnspan=4, sticky="w", padx=10, pady=(0, 10))

        btn_row = ctk.CTkFrame(form_card, fg_color="transparent")
        btn_row.pack(fill="x", padx=22, pady=(0, 16))

        ctk.CTkButton(
            btn_row, text="Issue Blood & Deduct Inventory", width=250, height=38,
            fg_color=COLORS["red"], hover_color=COLORS["red_hover"],
            font=("Arial", 13, "bold"), command=self.record_dispensing,
        ).pack(side="left", padx=(0, 10))

        ctk.CTkButton(
            btn_row, text="Reset Form", width=110, height=38,
            fg_color=COLORS["gray_btn"], hover_color=COLORS["gray_hover"],
            font=("Arial", 13, "bold"), command=self.reset_form,
        ).pack(side="left")

        # History Table Card
        table_card = create_card(self, title="Dispensing History")
        table_card.pack(fill="both", expand=True)

        filter_row = ctk.CTkFrame(table_card, fg_color="transparent")
        filter_row.pack(fill="x", padx=18, pady=(0, 10))

        ctk.CTkLabel(filter_row, text="Filter by Blood Group:", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).pack(
            side="left", padx=(0, 8)
        )
        self.cmb_filter_bg = ctk.CTkComboBox(
            filter_row, values=["All"] + BLOOD_GROUPS, width=120, height=34, state="readonly",
            command=lambda _v: self.load_dispensing(),
        )
        self.cmb_filter_bg.set("All")
        self.cmb_filter_bg.pack(side="left", padx=(0, 10))

        ctk.CTkButton(
            filter_row, text="Refresh", width=95, height=34,
            fg_color=COLORS["navy"], hover_color="#29456F", command=self.refresh_all,
        ).pack(side="left")

        self.table = DataTable(
            table_card,
            columns=("id", "date", "pid", "pname", "bg", "issued", "stock"),
            headings=("Tx ID", "Date", "Patient ID", "Patient Name", "Blood Group", "Issued (ml)", "Current Stock (ml)"),
            col_widths=(65, 105, 80, 180, 100, 105, 130),
            height=11,
        )
        self.table.pack(fill="both", expand=True, padx=16, pady=(0, 16))

        self.refresh_all()

    def refresh_all(self):
        self._load_patient_dropdown()
        self.load_dispensing()
        self._autofill_next_id()
        self._update_stock_hint()

    def _autofill_next_id(self):
        if self.backend is None:
            return
        try:
            next_id = self.backend.get_next_id("Dispensing", "Transaction_ID")
            self.ent_id.delete(0, "end")
            self.ent_id.insert(0, str(next_id))
        except Exception:
            pass

    def _load_patient_dropdown(self):
        if self.backend is None:
            return
        try:
            patients = self.backend.get_patients()
            self.patient_map.clear()
            options = []
            for p in patients:
                pid, first, last, _g, _dob, _age, needed_bg, _phones = p
                label = f"{pid} - {first} {last} (Needs: {needed_bg})"
                self.patient_map[label] = (pid, needed_bg)
                options.append(label)
            if options:
                self.cmb_patient.configure(values=options)
                self.cmb_patient.set(options[0])
                self.on_patient_change(options[0])
            else:
                self.cmb_patient.configure(values=["No patients available"])
                self.cmb_patient.set("No patients available")
        except Exception as e:
            messagebox.showerror("Database Error", str(e))

    def on_patient_change(self, selected_label):
        if selected_label in self.patient_map:
            _, needed_bg = self.patient_map[selected_label]
            self.cmb_bg.set(needed_bg)
            self._update_stock_hint()

    def _update_stock_hint(self):
        if self.backend is None:
            return
        bg = self.cmb_bg.get()
        try:
            avail = self.backend.get_blood_group_stock(bg)
            color = COLORS["green"] if avail >= 500 else (COLORS["amber"] if avail >= 300 else COLORS["red"])
            self.lbl_stock_hint.configure(
                text=f"Current Inventory for {bg}: {avail:,} ml available",
                text_color=color,
            )
        except Exception:
            self.lbl_stock_hint.configure(text="Available Stock: -- ml", text_color=COLORS["muted"])

    def load_dispensing(self):
        if self.backend is None:
            return
        try:
            rows = self.backend.get_dispensing(blood_group=self.cmb_filter_bg.get())
            self.table.set_rows(rows)
        except Exception as e:
            messagebox.showerror("Database Error", str(e))

    def record_dispensing(self):
        if self.backend is None:
            return
        tx_id = self.ent_id.get().strip()
        patient_label = self.cmb_patient.get()
        req_bg = self.cmb_bg.get()
        qty_str = self.ent_qty.get().strip()
        tx_date = self.ent_date.get().strip()

        if not tx_id.isdigit():
            messagebox.showwarning("Validation", "Transaction ID must be a valid integer.")
            return
        if patient_label not in self.patient_map:
            messagebox.showwarning("Validation", "Please select a valid patient.")
            return
        if not qty_str.isdigit():
            messagebox.showwarning("Validation", "Quantity Issued must be a positive integer.")
            return

        patient_id, _ = self.patient_map[patient_label]
        try:
            self.backend.add_dispensing(int(tx_id), patient_id, req_bg, int(qty_str), tx_date)
            messagebox.showinfo(
                "Dispensing Completed",
                f"Transaction #{tx_id} completed!\n{qty_str} ml of {req_bg} deducted from Inventory.",
            )
            self.load_dispensing()
            self.reset_form()
            self._update_stock_hint()
        except Exception as e:
            messagebox.showerror("Transaction Rolled Back", str(e))

    def reset_form(self):
        self.ent_qty.delete(0, "end")
        self.ent_qty.insert(0, "250")
        self.ent_date.delete(0, "end")
        self.ent_date.insert(0, date.today().isoformat())
        self._autofill_next_id()
