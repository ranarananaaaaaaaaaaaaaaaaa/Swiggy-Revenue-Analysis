--Retriveing Data From DataBase

select * from ['Swiggy Data$'];

--Changing The Name Of The Table

exec sp_rename ['Swiggy Data$'],'SwiggyData';

--Retriveing Data From DataBase

select * from SwiggyData;

--Data Cleaning 

--Changing Some Column's Name Into Proper Formate

exec sp_rename 'SwiggyData.[Order Date]','OrderDate','column';
exec sp_rename 'SwiggyData.[Restaurant Name]','RestaurantName','column';
exec sp_rename 'SwiggyData.[Dish Name]','DishName','column';
exec sp_rename 'SwiggyData.[Rating Count]','RatingCount','column';
exec sp_rename 'SwiggyData.Price(INR)','Price','column';

--Finding Dublicate Rows

select State,City,OrderDate,RestaurantName,Location,Category,
DishName,Price,Rating,RatingCount,count(*) as rc
from SwiggyData
group by State,City,OrderDate,RestaurantName,Location,Category,
DishName,Price,Rating,RatingCount
having count(*) > 1;

--Removing Dublicate Rows

with cte as (
		select *,ROW_NUMBER() over(partition by State,City,OrderDate,RestaurantName,Location,Category,
		DishName,Price,Rating,RatingCount
		order by (select null))
		as rn from SwiggyData
)
delete from cte where rn > 1;

--Finding Missing Values

select sum(case when State='' or State is null then 1 else 0 end) as null_State,
       sum(case when City='' or City is null then 1 else 0 end) as null_City,
	   sum(case when OrderDate='' or OrderDate is null then 1 else 0 end) as null_OrderDate,
	   sum(case when RestaurantName='' or RestaurantName is null then 1 else 0 end) as null_RestaurantName,
	   sum(case when Location='' or Location is null then 1 else 0 end) as null_Location,
	   sum(case when Category='' or Category is null then 1 else 0 end) as null_Category,
	   sum(case when DishName='' or DishName is null then 1 else 0 end) as null_DishName,
	   sum(case when Price is null then 1 else 0 end) as null_Price,
	   sum(case when Rating is null then 1 else 0 end) as null_Rating,
	   sum(case when RatingCount is null then 1 else 0 end) as null_RatingCount
from SwiggyData;

--Checking Spellings And Extra Spaces In The Text Columns

select distinct State from SwiggyData;
select distinct City from SwiggyData;
select distinct RestaurantName from SwiggyData;
select distinct Location from SwiggyData;
select distinct Category from SwiggyData;
select distinct DishName from SwiggyData;

--Removing Extra Spaces From Text Columns

update SwiggyData
set State=trim(State),
City=trim(City),
RestaurantName=trim(RestaurantName),
Location=trim(Location),
Category=trim(Category),
DishName=trim(DishName);

--Converting The datetime DataType of OrderDate Into date DataType

alter table SwiggyData
alter column OrderDate date;

-- Creating Star Schema for Data Modeling and Analytics

--Creating Dimension Tables

--Date Table

create table dimDate(
		DateID int identity(1,1) primary key,
		FullDate date,
		MonthName varchar(50),
		MonthNo int,
		YearNo int,
		DayNo int,
		DayName varchar(50),
		WeekDayNo int,
		WeekNo int
);

--Restaurant Table

create table dimRestaurant(
		RestaurantID int identity(1,1) primary key,
		RestaurantName varchar(100)
);

--Location Table

create table dimLocation(
		LocationID int identity(1,1) primary key,
		State varchar(50),
		City varchar(50),
		Location varchar(100)
);

--Dish Table

create table dimDish(
		DishID int identity(1,1) primary key,
		DishName varchar(100)
);

--Category Table

create table dimCategory(
		CategoryID int identity(1,1) primary key,
		Category varchar(100)
);

--Creating Fact Table

--FactSwiggyData

create table FactSwiggyData(
		OrderID int identity(1,1) primary key,
		DateID int not null,
		RestaurantID int not null,
		LocationID int not null,
		CategoryID int not null,
		DishID int not null,
		Price decimal(10,2),
		Rating decimal(10,2),
		RatingCount int,

foreign key (DateID) references dimDate(DateID),
foreign key (RestaurantID) references dimRestaurant(RestaurantID),
foreign key (LocationID) references dimLocation(LocationID),
foreign key (CategoryID) references dimCategory(CategoryID),
foreign key (DishID) references dimDish(DishID)
);

--Inserting Data Into Dimension Tables

--Date Table

insert into dimDate(FullDate,MonthName,MonthNo,YearNo,DayNo,DayName,WeekDayNo,WeekNo)
select distinct OrderDate,
	   datename(Month,OrderDate),
	   month(OrderDate),
	   year(OrderDate),
	   day(OrderDate),
	   datename(weekday,OrderDate),
	   datepart(weekday,OrderDate),
	   datepart(week,OrderDate)
from SwiggyData where OrderDate is not null;

--Restaurant Table

insert into dimRestaurant(RestaurantName)
select distinct RestaurantName from SwiggyData;

--Location Table

insert into dimLocation(State,City,Location)
select distinct State,City,Location from SwiggyData;

--Dish Table

insert into dimDish(DishName)
select distinct DishName from SwiggyData;

--Category Table

insert into dimCategory(Category)
select distinct Category from SwiggyData;

--Inserting Data Into Fact Table

--FactSwiggyData

insert into FactSwiggyData(DateID,RestaurantID,LocationID,CategoryID,DishID,Price,Rating,RatingCount)
select dd.DateID,
	   dr.RestaurantID,
	   dl.LocationID,
	   dc.CategoryID,
	   ddi.DishID,
	   s.Price,
	   s.Rating,
	   s.RatingCount
from dimDate dd inner join SwiggyData s
on dd.FullDate=s.OrderDate
inner join dimRestaurant dr on dr.RestaurantName=s.RestaurantName
inner join dimLocation dl on dl.State=s.State and dl.City=s.City and dl.Location=s.Location
inner join dimDish ddi on ddi.DishName=s.DishName
inner join dimCategory dc on dc.Category=s.Category;

--Star Schema Building

select * from FactSwiggyData f
inner join dimDate dd on f.DateID=dd.DateID
inner join dimRestaurant dr on f.RestaurantID=dr.RestaurantID
inner join dimLocation dl on f.LocationID=dl.LocationID
inner join dimDish ddi on f.DishID=ddi.DishID
inner join dimCategory dc on f.CategoryID=dc.CategoryID;

--Data Analysis

--Calculating KPI's

--Total Revenue

select sum(Price) as TotalRevenue from FactSwiggyData;

--Total Orders

select count(OrderID) as TotalOrders from FactSwiggyData;

--Average Rating

select round(avg(Rating),2) as AverageRating from FactSwiggyData;

--Average Order Value

select round((sum(Price)/count(OrderID)),2) as AverageOrderValue from FactSwiggyData;

--Business Insights

--Month Wise Total Revenue

select dd.MonthName,sum(f.Price) as TotalRevenue
from dimDate dd inner join FactSwiggyData f
on dd.DateID=f.DateID
group by dd.MonthName,dd.MonthNo
order by dd.MonthNo;

--Top 10 Restaurants By Total Revenue

select top 10 dr.RestaurantName,sum(f.Price) as TotalRevenue
from dimRestaurant dr inner join FactSwiggyData f
on dr.RestaurantID=f.RestaurantID
group by dr.RestaurantName
order by TotalRevenue desc;

--Top 10 Categories By Total Revenue

select top 10 dc.Category,sum(f.Price) as TotalRevenue
from dimCategory dc inner join FactSwiggyData f
on dc.CategoryID=f.CategoryID
group by dc.Category
order by TotalRevenue desc;

--Top Cities By TotalRevenue

select Top 10 dl.City,sum(f.Price) as TotalRevenue
from dimLocation dl inner join FactSwiggyData f
on dl.LocationID=f.LocationID
group by dl.City
order by TotalRevenue desc;

--Top 10 Dishes By Total Revenue

select top 10 ddi.DishName,sum(f.Price) as TotalRevenue
from dimDish ddi inner join FactSwiggyData f
on ddi.DishID=f.DishID
group by ddi.DishName
order by TotalRevenue desc;

--WeekDay Wise Total Orders

select dd.DayName,count(f.OrderID) as TotalOrders
from dimDate dd inner join FactSwiggyData f
on dd.DateID=f.DateID
group by dd.DayName,dd.WeekDayNo
order by dd.WeekDayNo;

--Revenue VS Rating Analysis

select top 20 dr.RestaurantName,sum(f.Price) as TotalRevenue,round(avg(f.Rating),2) as AverageRating
from dimRestaurant dr inner join FactSwiggyData f
on dr.RestaurantID=f.RestaurantID
group by dr.RestaurantName
order by TotalRevenue desc;