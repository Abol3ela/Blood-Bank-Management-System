import tkinter as tk
from tkinter import ttk
import customtkinter as ctk

BLOOD_GROUPS = ["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"]

COLORS = {
    "bg": "#F4F6F9",
    "card": "#FFFFFF",
    "border": "#E2E8F0",
    "navy": "#172B4D",
    "red": "#DC2626",
    "red_hover": "#B91C1C",
    "blue": "#2563EB",
    "blue_hover": "#1D4ED8",
    "green": "#16A34A",
    "green_hover": "#15803D",
    "amber": "#D97706",
    "gray_btn": "#64748B",
    "gray_hover": "#475569",
    "text": "#0F172A",
    "muted": "#64748B",
}


def stock_status(qty_ml):
    if qty_ml == 0:
        return "OUT OF STOCK", COLORS["red"], "#FEE2E2"
    if qty_ml < 300:
        return "CRITICAL", COLORS["red"], "#FEE2E2"
    if qty_ml < 500:
        return "LOW STOCK", COLORS["amber"], "#FEF3C7"
    return "OPTIMAL", COLORS["green"], "#DCFCE7"


def create_page_header(parent, title, subtitle, action_text=None, action_cmd=None):
    header = ctk.CTkFrame(parent, fg_color="transparent")
    header.pack(fill="x", pady=(0, 18))

    left = ctk.CTkFrame(header, fg_color="transparent")
    left.pack(side="left", fill="x", expand=True)

    ctk.CTkLabel(
        left,
        text=title,
        font=("Arial", 24, "bold"),
        text_color=COLORS["navy"],
        anchor="w",
    ).pack(anchor="w")

    ctk.CTkLabel(
        left,
        text=subtitle,
        font=("Arial", 13),
        text_color=COLORS["muted"],
        anchor="w",
    ).pack(anchor="w", pady=(2, 0))

    if action_text and action_cmd:
        ctk.CTkButton(
            header,
            text=action_text,
            height=36,
            corner_radius=8,
            fg_color=COLORS["navy"],
            hover_color="#29456F",
            font=("Arial", 13, "bold"),
            command=action_cmd,
        ).pack(side="right", padx=(10, 0))

    return header


def create_card(parent, title=None):
    card = ctk.CTkFrame(
        parent,
        fg_color=COLORS["card"],
        corner_radius=12,
        border_width=1,
        border_color=COLORS["border"],
    )
    if title:
        ctk.CTkLabel(
            card,
            text=title,
            font=("Arial", 16, "bold"),
            text_color=COLORS["navy"],
            anchor="w",
        ).pack(fill="x", padx=18, pady=(14, 8))
    return card


def create_kpi_card(parent, title, value, accent_color=COLORS["navy"], subtext=""):
    card = ctk.CTkFrame(
        parent,
        fg_color=COLORS["card"],
        corner_radius=12,
        border_width=1,
        border_color=COLORS["border"],
    )

    bar = ctk.CTkFrame(card, height=4, corner_radius=2, fg_color=accent_color)
    bar.pack(fill="x", padx=14, pady=(12, 8))

    ctk.CTkLabel(
        card,
        text=title,
        font=("Arial", 12, "bold"),
        text_color=COLORS["muted"],
        anchor="w",
    ).pack(fill="x", padx=16)

    val_lbl = ctk.CTkLabel(
        card,
        text=str(value),
        font=("Arial", 26, "bold"),
        text_color=COLORS["text"],
        anchor="w",
    )
    val_lbl.pack(fill="x", padx=16, pady=(4, 2))

    if subtext:
        ctk.CTkLabel(
            card,
            text=subtext,
            font=("Arial", 11),
            text_color=COLORS["muted"],
            anchor="w",
        ).pack(fill="x", padx=16, pady=(0, 12))
    else:
        ctk.CTkFrame(card, height=10, fg_color="transparent").pack()

    return card, val_lbl


class DataTable(ctk.CTkFrame):
    """Styled ttk.Treeview wrapper with scrollbars and alternating row stripes."""

    _style_configured = False

    def __init__(self, parent, columns, headings, col_widths=None, height=10, on_select=None):
        super().__init__(parent, fg_color="transparent")
        self.columns = columns
        self.on_select = on_select

        self._configure_style()

        tree_container = tk.Frame(self, bg="#FFFFFF", bd=0)
        tree_container.pack(fill="both", expand=True)

        self.tree = ttk.Treeview(
            tree_container,
            columns=columns,
            show="headings",
            height=height,
            style="BloodBank.Treeview",
            selectmode="browse",
        )

        vsb = ttk.Scrollbar(tree_container, orient="vertical", command=self.tree.yview)
        hsb = ttk.Scrollbar(tree_container, orient="horizontal", command=self.tree.xview)
        self.tree.configure(yscrollcommand=vsb.set, xscrollcommand=hsb.set)

        self.tree.grid(row=0, column=0, sticky="nsew")
        vsb.grid(row=0, column=1, sticky="ns")
        hsb.grid(row=1, column=0, sticky="ew")

        tree_container.grid_rowconfigure(0, weight=1)
        tree_container.grid_columnconfigure(0, weight=1)

        for idx, (col, head) in enumerate(zip(columns, headings)):
            width = col_widths[idx] if col_widths and idx < len(col_widths) else 120
            self.tree.heading(col, text=head, anchor="center")
            self.tree.column(col, width=width, minwidth=70, anchor="center")

        self.tree.tag_configure("odd", background="#FFFFFF")
        self.tree.tag_configure("even", background="#F8FAFC")

        if self.on_select:
            self.tree.bind("<<TreeviewSelect>>", self._handle_select)

    @classmethod
    def _configure_style(cls):
        if cls._style_configured:
            return
        style = ttk.Style()
        try:
            style.theme_use("clam")
        except tk.TclError:
            pass

        style.configure(
            "BloodBank.Treeview",
            background="#FFFFFF",
            foreground="#0F172A",
            rowheight=32,
            fieldbackground="#FFFFFF",
            font=("Arial", 10),
            borderwidth=0,
        )
        style.configure(
            "BloodBank.Treeview.Heading",
            background="#172B4D",
            foreground="#FFFFFF",
            font=("Arial", 10, "bold"),
            relief="flat",
            padding=(6, 8),
        )
        style.map(
            "BloodBank.Treeview",
            background=[("selected", "#DBEAFE")],
            foreground=[("selected", "#1E3A8A")],
        )
        style.map(
            "BloodBank.Treeview.Heading",
            background=[("active", "#29456F")],
        )
        cls._style_configured = True

    def _handle_select(self, _event):
        selected = self.tree.selection()
        if selected and self.on_select:
            values = self.tree.item(selected[0], "values")
            self.on_select(values)

    def set_rows(self, rows):
        for item in self.tree.get_children():
            self.tree.delete(item)
        for i, row in enumerate(rows):
            tag = "even" if i % 2 else "odd"
            self.tree.insert("", "end", values=row, tags=(tag,))

    def get_selected_values(self):
        selected = self.tree.selection()
        if not selected:
            return None
        return self.tree.item(selected[0], "values")
