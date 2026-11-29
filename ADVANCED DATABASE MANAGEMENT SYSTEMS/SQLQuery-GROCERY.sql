CREATE DATABASE SmartGroceryDB;
GO
USE SmartGroceryDB;
GO

-- 1. Categories Table
CREATE TABLE Categories (
Category_ID INT PRIMARY KEY IDENTITY(1,1),
Category_Name VARCHAR(50) NOT NULL,
Description TEXT
);

-- 2. Storage Locations
CREATE TABLE Storage_Locations (
Location_ID INT PRIMARY KEY IDENTITY(1,1),
Location_Name VARCHAR(50) NOT NULL
);

-- 3. Products Table
CREATE TABLE Products (
Product_ID INT PRIMARY KEY IDENTITY(1,1),
Name VARCHAR(100) NOT NULL,
Unit VARCHAR(20) NOT NULL,
Consumption_Period_Days INT NOT NULL CHECK(Consumption_Period_Days >0),
Category_ID INT,
FOREIGN KEY (Category_ID) REFERENCES Categories(Category_ID) ON DELETE SET NULL
);

-- 4. Home Inventory Table
CREATE TABLE Home_Inventory (
Inventory_ID INT PRIMARY KEY IDENTITY(1,1),
Product_ID INT NOT NULL,
Location_ID INT NOT NULL,
Current_Quantity INT NOT NULL CHECK(Current_Quantity>=0),
Last_Restocked_Date Date DEFAULT GETDATE(),
FOREIGN KEY (Product_ID) REFERENCES Products(Product_ID) ON DELETE CASCADE,
FOREIGN KEY (location_ID) REFERENCES Storage_Locations(location_ID) ON DELETE CASCADE
);

-- 5. Shopping List Table
CREATE TABLE Shopping_List (
Item_ID INT PRIMARY KEY IDENTITY(1,1),
Item_Name VARCHAR(100) NOT NULL,
Required_Quantity INT NOT NULL CHECK(Required_Quantity>0),
Source_Type VARCHAR(20) DEFAULT 'MANUAL',
Status VARCHAR(20) DEFAULT 'Pending'
);

-- 6. Shopping Trip Table
CREATE TABLE Shopping_Trips (
Trip_ID INT PRIMARY KEY IDENTITY(1,1),
Trip_Date DATETIME DEFAULT GETDATE(),
Total_Amount DECIMAL(10,2) DEFAULT 0.00 CHECK(Total_Amount>=0)
);

-- 7. Trip Items Table (Weak Entity)
CREATE TABLE Trip_Items (
Trip_ID INT NOT NULL,
Item_No INT NOT NULL,
Product_ID INT NOT NULL,
Quantity INT NOT NULL CHECK(Quantity > 0),
Price DECIMAL(10,2) not null CHECK(Price > 0),
PRIMARY KEY (Trip_ID,Item_No),
FOREIGN KEY (Trip_ID) REFERENCES Shopping_Trips(Trip_ID) ON DELETE CASCADE,
FOREIGN KEY (Product_ID) REFERENCES Products(Product_ID) ON DELETE CASCADE
);


--Sample Data Insertion

INSERT INTO Categories (Category_Name, Description) values
('Fresh Food','Dairy, eggs, and fresh produce'),
('Pantry','Dry goods, grains, and spices');

INSERT INTO Storage_Locations (Location_Name) values
('Refrigerator'),
('Kitchen Pantry');

INSERT INTO Products(Name,Unit,Consumption_Period_Days,Category_ID) values
('Eggs 30','Carton',7,1),
('Milk 1 L','Bottle',3,1),
('Rice 5kg','Bag',60,2);

INSERT INTO Home_Inventory (Product_ID, Location_ID,Current_Quantity, Last_Restocked_Date)values
(1,1,0,getdate()),
(3,2,1,getdate());

INSERT INTO Shopping_List(Item_Name,Required_Quantity,Source_Type,Status)VALUES
('Speciality coffee bean',1,'Manual','Pending');


select * from Shooping_List;



CREATE TRIGGER tag_Auto_Add_To_Shopping_List
ON Home_Inventory
AFTER UPDATE, INSERT
AS
BEGIN
SET NOCOUNT ON;
INSERT INTO Shopping_List(Item_Name,Required_Quantity,Source_Type,Status)
SELECT
p.Name,
1 AS Required_Quantity,
'Atomatic' AS Source_Type,
'Pending' As Status
from inserted i
join Products p on i.Product_ID=p.Product_ID
where i.Current_Quantity=0
and not exists(
select 1 from Shopping_List sl
where sl.Item_Name=p.Name and sl.Status='pending')
end;
go


Create view View_Pending_Grocery_Needs AS
select 
 p.Name as Product_Name,
 sl.Location_Name,
 hi.Current_Quantity,
 hi.Last_Restocked_Date,
 DATEADD(day,p.Consumption_Period_Days, hi.Last_Restocked_Date) as Estimated_Depletion_date,
CASE
WHEN hi.Current_Quantity=0 THEN 'Out of Stock'
WHEN DATEADD(day,p.Consumption_Period_Days, hi.Last_Restocked_Date) <=GETDATE()
 then 'Consumption Period Over'
ELSE 'Stock OK'
END AS Replenishment_Reason
from Home_Inventory hi
join Products p on hi.product_ID=p.Product_ID
join Storage_Locations sl on hi.Location_ID=sl.Location_ID
WHERE hi.Current_Quantity=0
 or DATEADD(day,p.Consumption_Period_Days, hi.Last_Restocked_Date) <=GETDATE();
 GO

CREATE INDEX idx_product_name on Products(Name);
CREATE INDEX idx_inventory_product on Home_Inventory(Product_ID);

-- Tests
-- 1- TRIGGERS
UPDATE Home_Inventory 
SET Current_Quantity = 0 
WHERE Product_ID = 1;

SELECT * FROM Shopping_List;

-- 2 Manual list
INSERT INTO Shopping_List (Item_Name, Required_Quantity, Source_Type, Status) 
VALUES ('Bread', 1, 'Manual', 'Pending');

SELECT * FROM Shopping_List;

-- 3 view

SELECT * FROM View_Pending_Grocery_Needs;

-- 4 constraints check test

UPDATE Home_Inventory 
SET Current_Quantity = -1 
WHERE Inventory_ID = 1;