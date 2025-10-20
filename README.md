## What are Triggers?

#### 1. What are Triggers

* **Definition**: Triggers are stored procedures that are automatically executed or fired when specific events occur in a table or view.
* **Functionality**: They are executed in response to events such as INSERT, UPDATE, or DELETE.

#### 2. Why we use Triggers in projects

* **Task automation**: To perform automatic actions that are necessary after modifications to the database, such as maintaining logs or updating related tables.
* **Data integrity**: To ensure data consistency and validation by applying business rules directly to the database.

#### 3. Origin and purpose of creating Triggers

* **History**: Triggers were created to provide a way to automatically respond to modification events in databases, allowing procedures to be executed automatically and transparently.
* **Problems solved**: Before triggers, many of these tasks had to be controlled manually in the application code, which could lead to errors and inconsistencies.

1. **Employee Table**:
    
    * Stores employee data, including ID, name, salary, and hire date.
2. **Employee_Audit Table**:
    
    * Stores the history of changes to employee salaries, including the old salary, the new salary, and the date of the change.

```sql
-- Create table Employee
CREATE TABLE Employee (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(100),
    salary DECIMAL(10, 2),
    hiring_date DATE
);

-- Create table Employee_Audit
CREATE TABLE Employee_Audit (
    id INT,
    previous_salary DECIMAL(10, 2),
    new_salary DECIMAL(10, 2),
    salary_modified_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id) REFERENCES Employee(id)
);

-- Inserting data in Employee
INSERT INTO Employee (nome, salary, hiring_date) VALUES ('Maria', 5000.00, '2021-06-01');
INSERT INTO Employee (nome, salary, hiring_date) VALUES ('Bruno', 4500.00, '2021-07-15');
INSERT INTO Employee (nome, salary, hiring_date) VALUES 
('Ana', 4000.00, '2022-01-10');
INSERT INTO Employee (nome, salary, hiring_date) VALUES ('Pedro', 5500.00, '2022-03-20');
INSERT INTO Employee (nome, salary, hiring_date) VALUES ('Lucas', 4700.00, '2022-05-25');
```

### Trigger Creation

The trigger `trg_salary_modified` will be triggered after a salary update in the `Employee` table. It will record the details of the modification in the `Employee_Audit` table.

```sql
-- Create trigger for updating salaries audit
CREATE OR REPLACE FUNCTION register_audit_salary() RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO Employee_Audit (id, previous_salary, new_salary)
    VALUES (OLD.id, OLD.salary, NEW.salary);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_salary_modified
AFTER UPDATE OF salary ON Employee
FOR EACH ROW
EXECUTE FUNCTION register_audit_salary();
```

This example creates a complete infrastructure for monitoring salary changes, ensuring that any adjustments are properly recorded, providing a clear and useful audit trail for future analysis.

To verify that the trigger is working correctly, we can perform an `UPDATE` command on one of the employees' salaries and then query the `Employee_Audit` table to see if the change was recorded as expected. Let's do this with the employee named ‘Ana’.

### Salary Update Command

```sql
-- Updates Ana's salary
UPDATE Employee SET salary = 4300.00 WHERE nome = 'Ana';
```

### Query the Audit Table

After performing the update, we can check the `Employee_Audit` table to ensure that the salary change was recorded.

```sql
-- Query the Employee_Audit table to check for changes
SELECT * FROM Employee_Audit WHERE id = (SELECT id FROM Employee WHERE nome = 'Ana');
```

This SQL command will return the records from the audit table that correspond to the employee ‘Ana’. You should see a row with the old salary (4000.00), the new salary (4300.00), and the date/time of the modification, indicating that the trigger operated as expected.

## Example with Inventory Challenge

In this exercise, you will implement a simple inventory management system for a shop that sells T-shirts such as Basica, Dados, and Verao. The shop needs to ensure that sales are only recorded if there is sufficient stock to fulfil orders. You will be responsible for creating a trigger in the database that prevents the insertion of sales that exceed the available quantity of products.

```sql
-- Create table Product
CREATE TABLE Product (
    cod_prod INT PRIMARY KEY,
    descript VARCHAR(50) UNIQUE,
    qty_available INT NOT NULL DEFAULT 0
);

-- Inserting data in Products
INSERT INTO Product VALUES (1, 'Basica', 10);
INSERT INTO Product VALUES (2, 'Dados', 5);
INSERT INTO Product VALUES (3, 'Verao', 15);

-- Create table SalesRegister
CREATE TABLE SalesRegister (
    cod_sales SERIAL PRIMARY KEY,
    cod_prod INT,
    qty_sold INT,
    FOREIGN KEY (cod_prod) REFERENCES Product(cod_prod) ON DELETE CASCADE
);
```

```sql
-- Creating trigger
CREATE OR REPLACE FUNCTION check_stock() RETURNS TRIGGER AS $$
DECLARE
    qty_current INTEGER;
BEGIN
    SELECT qty_available INTO qty_current
    FROM Product WHERE cod_prod = NEW.cod_prod;
    IF qty_current < NEW.qty_sold THEN
        RAISE EXCEPTION 'Unavailable quantity in stock';
    ELSE
        UPDATE Product SET qty_available = qty_available - NEW.qty_sold
        WHERE cod_prod = NEW.cod_prod;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_stock 
BEFORE INSERT ON SalesRegister
FOR EACH ROW 
EXECUTE FUNCTION check_stock();
```
    
```sql
-- Attempt to sell 5 units of Basico (should be successful, as there are 10 units available)
INSERT INTO SalesRegister (cod_prod, qty_sold) VALUES (1, 5);

-- Attempt to sell 6 units of Data (should be successful, as there are 5 units available and the quantity sold does not exceed stock)
INSERT INTO SalesRegister (cod_prod, qty_sold) VALUES (2, 5);

-- Attempt to sell 16 units of Versao (should fail, as there are only 15 units available)
INSERT INTO SalesRegister (cod_prod, qty_sold) VALUES (3, 16);
```

## Initial Configuration

### Manually

Use the provided SQL file, `trigger.sql`, to populate your database.

### With Docker and Docker Compose

**Pre-requisite**: Install Docker and Docker Compose

* [Getting started with Docker](https://www.docker.com/get-started)
* [Installing Docker Compose](https://docs.docker.com/compose/install/)

### Steps for configuration with Docker:

1. **Start Docker Compose** Run the command below to start the services:
    
    ```
    docker-compose up
    ```
    
    Wait for configuration messages, such as:
    
    ```csharp
    Creating network "northwind_psql_db" with driver "bridge"
    Creating volume "northwind_psql_db" with default driver
    Creating volume "northwind_psql_pgadmin" with default driver
    Creating pgadmin ... done
    Creating db      ... done
    ```
       
2. **Connect to PgAdmin** Access PgAdmin via the URL: [http://localhost:5050](http://localhost:5050), using the password `postgres`. 

Configure a new server in PgAdmin:
    
    * **General tab**:
        * Name: db
    * **Connection tab**:
        * Host name: db
        * Username: postgres
        * Password: postgres 
    Then select the trigger database.

3. **Stop Docker Compose** Stop the server started by the `docker-compose up` command using Ctrl-C and remove the containers with:
    
    ```
    docker-compose down
    ```
    
4. **Files and Persistence** Your modifications to the Postgres databases will be persisted in the Docker volume `postgresql_data` and can be recovered by restarting Docker Compose with `docker-compose up`. To delete the database data, run:
    
    ```
    docker-compose down -v
    ```