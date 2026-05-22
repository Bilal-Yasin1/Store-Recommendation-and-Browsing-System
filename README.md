# SRABS - Store Recommendation and Browsing System

A Database Management System (DBMS) project for browsing and recommending products. This project includes a PostgreSQL database for structured product data storage, a Node.js Express backend, and a React frontend.

## 🗂️ Project Structure

- **`srabs-app/backend/`**: Node.js/Express server that exposes RESTful APIs and connects to the PostgreSQL database.
- **`srabs-app/frontend/`**: React application providing the user interface for browsing and viewing recommendations.
- **`CatCreator.py` / `ProdCreator.py`**: Python scripts used to parse the initial dataset (`uk_perfect_products.csv`) and seed the PostgreSQL database.
- **`srabs-app/srabs_schema_backup.sql`**: A SQL dump of the database schema for quick setup.
- **`DBMS_project_report.docx`**: The final project report detailing the database schema, E-R diagrams, and application architecture.

## 🚀 Getting Started

### 1. Database Setup
1. Ensure you have [PostgreSQL](https://www.postgresql.org/) installed and running.
2. Create a database named `SRABS_DB`.
3. Restore the schema using the provided backup:
   ```bash
   psql -U postgres -d SRABS_DB -f srabs-app/srabs_schema_backup.sql
   ```
4. Run the Python scripts to populate the tables if you need initial data:
   ```bash
   python CatCreator.py
   python ProdCreator.py
   ```

### 2. Backend Setup
1. Navigate to the backend directory:
   ```bash
   cd srabs-app/backend
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Create a `.env` file in the `backend` directory with your database credentials (do NOT commit this file to GitHub):
   ```env
   DB_USER=postgres
   DB_PASSWORD=your_password
   DB_HOST=localhost
   DB_PORT=5432
   DB_NAME=SRABS_DB
   ```
4. Start the backend server:
   ```bash
   node server.js
   ```

### 3. Frontend Setup
1. Navigate to the frontend directory:
   ```bash
   cd srabs-app/frontend
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Start the React development server:
   ```bash
   npm start
   ```

## 📄 License
This project is licensed under the MIT License.
