import csv
import psycopg2

# Database connection details
DB_PARAMS = {
    "dbname": "SRABS_DB",
    "user": "postgres",
    "password": "1910",
    "host": "localhost"
}

def populate_categories(csv_file):
    conn = psycopg2.connect(**DB_PARAMS)
    cur = conn.cursor()

    with open(csv_file, 'r', encoding='utf-8') as f:
        reader = csv.DictReader(f)
        rows = list(reader) # Store rows to avoid re-reading the file

        # PASS 1: Insert Parent Categories (category_1)
        print("Inserting Parent Categories...")
        for row in rows:
            cur.execute("""
                INSERT INTO categories (name, parent_id)
                VALUES (%s, NULL)
                ON CONFLICT (name) DO NOTHING;
            """, (row['category_1'],))
        
        conn.commit() # Commit parents so we can look up their IDs

        # PASS 2: Insert Child Categories (category_2)
        print("Inserting Sub-categories...")
        for row in rows:
            # 1. Get the ID of the parent
            cur.execute("SELECT id FROM categories WHERE name = %s", (row['category_1'],))
            parent_id = cur.fetchone()[0]

            # 2. Insert the child category linked to that parent
            cur.execute("""
                INSERT INTO categories (name, parent_id)
                VALUES (%s, %s)
                ON CONFLICT (name) DO NOTHING;
            """, (row['category_2'], parent_id))

        conn.commit()
    
    cur.close()
    conn.close()
    print("Category hierarchy complete!")

if __name__ == "__main__":
    populate_categories('uk_perfect_products.csv')