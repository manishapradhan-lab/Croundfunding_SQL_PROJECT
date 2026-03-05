create database cf_project;
use cf_project;

select count(*) from calendar;

UPDATE calendar
SET DATE = DATE_FORMAT(STR_TO_DATE(DATE, '%d-%m-%Y'), '%Y-%m-%d');

select * from calendar;

select count(*) from creator;
select count(*) from project;
select count(*) from category;
select count(*) from location;

set global local_infile=on;

create table creator ( id text,name text);

LOAD DATA LOCAL INFILE 'C:/Users/shaik/OneDrive/Documents/CF4_CSV_FILES/Cf_creator.csv'
INTO TABLE creator
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

select * from creator;


create table project(
id text,state text,name text,country text,creator_id text,location_id text,category_id text, 
created_date date,deadline_date date,updated_date date,state_changed_date date,successful_date date,launched_date date, 
goal decimal(25,0),pledged decimal(25,0), 
currency text,currency_symbol text, 
usd_pledged decimal(25,0), 
static_usd_rate int,backers_count int, 
spotlight boolean,staff_pick boolean,
blurb text, 
currency_trailing_code boolean,disable_communication boolean);

LOAD DATA LOCAL INFILE 'C:/Users/shaik/OneDrive/Documents/CF_UTF-8_FILES/CF_Proj.csv'
INTO TABLE project
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

select * from project;


create table category ( id text,
name text ,
parent_id text ,
position text);

create table location ( id text ,
displayable_name text ,
type text ,
name text ,
state text ,
short_name text ,
is_root boolean, 
country text);


alter table project add column Goal_Amount DECIMAL(25,0);
UPDATE project SET Goal_Amount = goal * static_usd_rate;

alter table project add column Amount_Raised DECIMAL(25,0);
UPDATE project SET Amount_Raised = pledged*usd_pledged;

### KPI'S
# TOTAL PROJECTS
select count(*) Total_Projects from project;

# TOTAL BACKERS
select sum(backers_count) as Total_Backers from project;

# TOTAL AMOUNT_RAISED
select concat(round(sum(amount_raised/1000000000000),2),' Trillion') as Amount_Raised from project;

# TOTAL CREATORS
select concat(round(count(cast(id as unsigned)) / 1000, 2), ' K') AS Total_Creators
from creator;

# SUCCESS RATE
select concat(round((sum(case when state = 'successful' then 1 else 0 end) / COUNT(*))*100,2)," %") AS success_rate 
from project;


### QUERIES
#1 SUCCESSFUL VS FAILED PROJECTS
select state, concat(round(count(cast(state as unsigned)) / 1000, 2), ' K') Projects_Count
from project where state in ("successful","failed") 
group by state;

#2 PROJECTS COUNT EXCEEDED THEIR GOAL AMOUNT
select concat(round(COUNT(*)/1000,0)," K") Exceeded_GoalCount 
from project
where amount_raised > goal_amount;

#3 PROJECTS COUNT BY MONTH
select c.MONTHFULLNAME as MonthName, count(p.created_date) as Projects_Count 
from project as p join calendar c on p.created_date = c.date group by c.MONTHFULLNAME,c.monthno order by c.monthno;

#4 TOP 5 CATEGORYWISE BACKERS
select cat.name as Category,concat(round(sum(p.backers_count)/1000000,2)," M") as Backers from project as p
join category cat on p.category_id = cat.id group by cat.name order by Backers desc limit 5;

#5 STATEWISE OUTCOME
select State,concat(round(sum(Amount_Raised)/1000000000000,2)," T") Amount_Raised from Project group by state order by sum(Amount_Raised) desc;

#6 TOP 3 SUCCESSFUL PROJECT CREATORS BY AMOUNT_RAISED
select c.name Creators,sum(p.Amount_raised) Amount_raised from project as p join creator as c 
on p.creator_id = c.id where state="Successful" group by c.name order by Amount_raised desc limit 3;

#7 PROJECT OVERVIEW USING VIEW 
CREATE VIEW CF_Project_View AS
SELECT 
    p.id,p.state,p.name as Project_Name,p.country,p.amount_raised,l.type,c.name as Creator_Name,
    cat.name as Category_Name,cal.Year,cal.FINANCIALQUARTER
FROM project p
LEFT JOIN location l ON p.location_id = l.id
LEFT JOIN creator c ON p.creator_id = c.id
LEFT JOIN category cat ON p.category_id = cat.id
LEFT JOIN calendar cal ON p.created_date = cal.date;

select * from CF_Project_View;

#8 STORED PROCEDURE FOR ALL THE KPI'S
call cf_project.`KPI'S`();

#9 RANKWISE LOCATIONS BASED ON AMOUNT_RAISED
select l.type Location,concat(round(sum(Amount_Raised)/1000000000000,2)," T") Amount_Raised,
dense_rank() over (order by sum(amount_raised) desc) as Rnk 
from project p join location l on l.id = p.location_id group by l.type;

