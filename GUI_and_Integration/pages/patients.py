from tkinter import messagebox
import customtkinter as ctk
from pages.ui_helpers import (
    BLOOD_GROUPS,
    COLORS,
    DataTable,
    create_card,
    create_page_header,
)


class PatientsPage(ctk.CTkFrame):
    def __init__(self, master, backend=None):
        super().__init__(master, fg_color="transparent")
        self.backend = backend
        self.pack(fill="both", expand=True, padx=25, pady=20)

        create_page_header(
            self,
            title="Patients Management",
            subtitle="Register, update, search, and manage patients and their required blood groups",
        )

        # Form Card
        form_card = create_card(self, title="Patient Details")
        form_card.pack(fill="x", pady=(0, 16))

        grid = ctk.CTkFrame(form_card, fg_color="transparent")
        grid.pack(fill="x", padx=18, pady=(4, 12))
        for i in range(4):
            grid.grid_columnconfigure(i, weight=1)

        # Row 0
        self.ent_id = self._add_field(grid, 0, 0, "Patient ID *", "Auto-filled")
        self.ent_first = self._add_field(grid, 0, 1, "First Name *", "e.g. Mona")
        self.ent_last = self._add_field(grid, 0, 2, "Last Name *", "e.g. Ali")

        ctk.CTkLabel(grid, text="Gender *", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=0, column=3, sticky="w", padx=6, pady=(4, 2)
        )
        self.cmb_gender = ctk.CTkComboBox(grid, values=["M", "F"], state="readonly", height=34)
        self.cmb_gender.set("M")
        self.cmb_gender.grid(row=1, column=3, sticky="ew", padx=6, pady=(0, 10))

        # Row 2
        self.ent_dob = self._add_field(grid, 2, 0, "Date of Birth (YYYY-MM-DD) *", "e.g. 2002-08-15")

        ctk.CTkLabel(grid, text="Needed Blood Group *", font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=2, column=1, sticky="w", padx=6, pady=(4, 2)
        )
        self.cmb_bg = ctk.CTkComboBox(grid, values=BLOOD_GROUPS, state="readonly", height=34)
        self.cmb_bg.set("A+")
        self.cmb_bg.grid(row=3, column=1, sticky="ew", padx=6, pady=(0, 10))

        ctk.CTkLabel(
            grid,
            text="Phone Number(s) (comma-separated, 01x...)",
            font=("Arial", 12, "bold"),
            text_color=COLORS["navy"],
        ).grid(row=2, column=2, columnspan=2, sticky="w", padx=6, pady=(4, 2))
        self.ent_phones = ctk.CTkEntry(grid, height=34, placeholder_text="e.g. 01012345678, 01112345678")
        self.ent_phones.grid(row=3, column=2, columnspan=2, sticky="ew", padx=6, pady=(0, 10))

        # Action Buttons
        btn_row = ctk.CTkFrame(form_card, fg_color="transparent")
        btn_row.pack(fill="x", padx=22, pady=(0, 16))

        ctk.CTkButton(
            btn_row, text="Add Patient", width=130, height=36,
            fg_color=COLORS["green"], hover_color=COLORS["green_hover"],
            font=("Arial", 13, "bold"), command=self.add_patient,
        ).pack(side="left", padx=(0, 8))

        ctk.CTkButton(
            btn_row, text="Update Selected", width=140, height=36,
            fg_color=COLORS["blue"], hover_color=COLORS["blue_hover"],
            font=("Arial", 13, "bold"), command=self.update_patient,
        ).pack(side="left", padx=(0, 8))

        ctk.CTkButton(
            btn_row, text="Delete Selected", width=140, height=36,
            fg_color=COLORS["red"], hover_color=COLORS["red_hover"],
            font=("Arial", 13, "bold"), command=self.delete_patient,
        ).pack(side="left", padx=(0, 8))

        ctk.CTkButton(
            btn_row, text="Clear Form", width=110, height=36,
            fg_color=COLORS["gray_btn"], hover_color=COLORS["gray_hover"],
            font=("Arial", 13, "bold"), command=self.clear_form,
        ).pack(side="left")

        # Table Card
        table_card = create_card(self, title="Registered Patients")
        table_card.pack(fill="both", expand=True)

        search_row = ctk.CTkFrame(table_card, fg_color="transparent")
        search_row.pack(fill="x", padx=18, pady=(0, 10))

        self.ent_search = ctk.CTkEntry(
            search_row, width=280, height=34, placeholder_text="Search by Patient ID or Name..."
        )
        self.ent_search.pack(side="left", padx=(0, 8))
        self.ent_search.bind("<Return>", lambda _e: self.load_patients())

        self.cmb_filter_bg = ctk.CTkComboBox(
            search_row, values=["All"] + BLOOD_GROUPS, width=120, height=34, state="readonly",
            command=lambda _v: self.load_patients(),
        )
        self.cmb_filter_bg.set("All")
        self.cmb_filter_bg.pack(side="left", padx=(0, 8))

        ctk.CTkButton(
            search_row, text="Search", width=95, height=34,
            fg_color=COLORS["navy"], hover_color="#29456F", command=self.load_patients,
        ).pack(side="left", padx=(0, 6))

        ctk.CTkButton(
            search_row, text="Reset", width=80, height=34,
            fg_color=COLORS["gray_btn"], hover_color=COLORS["gray_hover"], command=self.reset_filters,
        ).pack(side="left")

        self.table = DataTable(
            table_card,
            columns=("id", "first", "last", "gender", "dob", "age", "bg", "phones"),
            headings=("ID", "First Name", "Last Name", "Gender", "DOB", "Age", "Needed Group", "Phone Number(s)"),
            col_widths=(55, 115, 115, 65, 100, 55, 105, 210),
            height=11,
            on_select=self.on_row_select,
        )
        self.table.pack(fill="both", expand=True, padx=16, pady=(0, 16))

        self.load_patients()
        self._autofill_next_id()

    def _add_field(self, parent, label_row, col, label_text, placeholder):
        ctk.CTkLabel(parent, text=label_text, font=("Arial", 12, "bold"), text_color=COLORS["navy"]).grid(
            row=label_row, column=col, sticky="w", padx=6, pady=(4, 2)
        )
        ent = ctk.CTkEntry(parent, height=34, placeholder_text=placeholder)
        ent.grid(row=label_row + 1, column=col, sticky="ew", padx=6, pady=(0, 10))
        return ent

    def _autofill_next_id(self):
        if self.backend is None:
            return
        try:
            next_id = self.backend.get_next_id("Patient", "Patient_ID")
            self.ent_id.delete(0, "end")
            self.ent_id.insert(0, str(next_id))
        except Exception:
            pass

    def load_patients(self):
        if self.backend is None:
            return
        try:
            rows = self.backend.get_patients(
                search_text=self.ent_search.get(),
                blood_group=self.cmb_filter_bg.get(),
            )
            self.table.set_rows(rows)
        except Exception as e:
            messagebox.showerror("Database Error", str(e))

    def reset_filters(self):
        self.ent_search.delete(0, "end")
        self.cmb_filter_bg.set("All")
        self.load_patients()

    def on_row_select(self, values):
        if not values:
            return
        self.ent_id.delete(0, "end")
        self.ent_id.insert(0, values[0])
        self.ent_first.delete(0, "end")
        self.ent_first.insert(0, values[1])
        self.ent_last.delete(0, "end")
        self.ent_last.insert(0, values[2])
        self.cmb_gender.set(values[3])
        self.ent_dob.delete(0, "end")
        self.ent_dob.insert(0, values[4])
        self.cmb_bg.set(values[6])
        self.ent_phones.delete(0, "end")
        self.ent_phones.insert(0, values[7])

    def _validate_inputs(self):
        patient_id = self.ent_id.get().strip()
        first = self.ent_first.get().strip()
        last = self.ent_last.get().strip()
        dob = self.ent_dob.get().strip()
        if not patient_id.isdigit():
            messagebox.showwarning("Validation", "Patient ID must be a valid integer.")
            return None
        if not first or not last or not dob:
            messagebox.showwarning("Validation", "Please fill in First Name, Last Name, and Date of Birth.")
            return None
        return (
            int(patient_id),
            first,
            last,
            self.cmb_gender.get(),
            dob,
            self.cmb_bg.get(),
            self.ent_phones.get(),
        )

    def add_patient(self):
        if self.backend is None:
            return
        data = self._validate_inputs()
        if not data:
            return
        try:
            self.backend.add_patient(*data)
            messagebox.showinfo("Success", f"Patient #{data[0]} ({data[1]} {data[2]}) added successfully.")
            self.load_patients()
            self.clear_form()
        except Exception as e:
            messagebox.showerror("Error Adding Patient", str(e))

    def update_patient(self):
        if self.backend is None:
            return
        data = self._validate_inputs()
        if not data:
            return
        try:
            self.backend.update_patient(*data)
            messagebox.showinfo("Success", f"Patient #{data[0]} updated successfully.")
            self.load_patients()
        except Exception as e:
            messagebox.showerror("Error Updating Patient", str(e))

    def delete_patient(self):
        if self.backend is None:
            return
        patient_id = self.ent_id.get().strip()
        if not patient_id.isdigit():
            messagebox.showwarning("Selection Required", "Please select a patient from the table first.")
            return
        if not messagebox.askyesno("Confirm Delete", f"Are you sure you want to delete Patient #{patient_id}?"):
            return
        try:
            self.backend.delete_patient(int(patient_id))
            messagebox.showinfo("Deleted", f"Patient #{patient_id} deleted successfully.")
            self.load_patients()
            self.clear_form()
        except Exception as e:
            messagebox.showerror("Delete Blocked", str(e))

    def clear_form(self):
        self.ent_first.delete(0, "end")
        self.ent_last.delete(0, "end")
        self.ent_dob.delete(0, "end")
        self.ent_phones.delete(0, "end")
        self.cmb_gender.set("M")
        self.cmb_bg.set("A+")
        self._autofill_next_id()
