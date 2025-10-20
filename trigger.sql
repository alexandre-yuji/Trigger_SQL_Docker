--
-- PostgreSQL database dump
--

SET statement_timeout = 0;
SET lock_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SET check_function_bodies = false;
SET client_min_messages = warning;



SET default_tablespace = '';

SET default_with_oids = false;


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
INSERT INTO Employee (nome, salary, hiring_date) VALUES ('Ana', 4000.00, '2022-01-10');
INSERT INTO Employee (nome, salary, hiring_date) VALUES ('Pedro', 5500.00, '2022-03-20');
INSERT INTO Employee (nome, salary, hiring_date) VALUES ('Lucas', 4700.00, '2022-05-25');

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

-- Update Ana's salary
--UPDATE Employee SET salary = 4300.00 WHERE nome = 'Ana';

-- Check table Employee_Audit to see the changes
--SELECT * FROM Employee_Audit WHERE id = (SELECT id FROM Employee WHERE nome = 'Ana');


--------------------------------------------------------------------------------------------------------

-- Challenge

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

-- Attempt to sell 5 units of Basico (should be successful, as there are 10 units available)
--INSERT INTO SalesRegister (cod_prod, qty_sold) VALUES (1, 5);

-- Attempt to sell 6 units of Data (should be successful, as there are 5 units available and the quantity sold does not exceed stock)
--INSERT INTO SalesRegister (cod_prod, qty_sold) VALUES (2, 5);

-- Attempt to sell 16 units of Versao (should fail, as there are only 15 units available)
--INSERT INTO SalesRegister (cod_prod, qty_sold) VALUES (3, 16);