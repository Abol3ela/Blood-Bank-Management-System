import db_connection

# ==========================================
# 1. Donor Management
# ==========================================

def add_donor(first_name, last_name, blood_group, phone, age, gender):

    print(f"Logic: Adding donor {first_name} {last_name} with Blood Group {blood_group}")
    pass

def get_all_donors():

    print("Logic: Fetching all donors...")
    return []

def delete_donor(donor_id):

    print(f"Logic: Deleting donor ID {donor_id}")
    pass

# ==========================================
# 2. Inventory Management
# ==========================================

def get_inventory():
    
    print("Logic: Fetching blood inventory...")
    return []

# ==========================================
# 3. Dispensing / Issuing
# ==========================================

def issue_blood(blood_group, quantity, recipient_name):
    
    print(f"Logic: Issuing {quantity} units of {blood_group} to {recipient_name}")
    pass