-- 1. Customer count
SELECT COUNT(*) as total_customers
FROM Sales.Customer;

-- 2. Total revenue
SELECT SUM(TotalDue) as total_revenue
FROM Sales.SalesOrderHeader;

-- 3. Top 5 products
SELECT TOP 5
    Name,
    ListPrice
FROM Production.Product
ORDER BY ListPrice DESC;