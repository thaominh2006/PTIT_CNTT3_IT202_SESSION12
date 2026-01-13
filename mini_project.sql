drop database if exists StudentDB;
create database StudentDB;
use StudentDB;

create table department (
	DeptID char(5) primary key,
    DeptName varchar(50) not null
);
create table student (
	StudentID char(6) primary key,
    FullName varchar(50),
    Gender varchar(10),
    BirthDate date,
    DeptID char(5),
    foreign key (DeptID) references Department(DeptID)
);
create table course (
	CourseID char(6) primary key,
    CourseName varchar(50),
    Credits int
);
create table enrollment (
	StudentID char(6),
    CourseID char(6),
    Score float,
    primary key (StudentID, CourseID),
    foreign key (StudentID) references Student(StudentID),
    foreign key (CourseID) references Course(CourseID)
);

insert into department values
('IT','Information Technology'),
('BA','Business Administration'),
('ACC','Accounting');

insert into student values
('S00001','Nguyen An','Male','2003-05-10','IT'),
('S00002','Tran Binh','Male','2003-06-15','IT'),
('S00003','Le Hoa','Female','2003-08-20','BA'),
('S00004','Pham Minh','Male','2002-12-12','ACC'),
('S00005','Vo Lan','Female','2003-03-01','IT'),
('S00006','Do Hung','Male','2002-11-11','BA'),
('S00007','Nguyen Mai','Female','2003-07-07','ACC'),
('S00008','Tran Phuc','Male','2003-09-09','IT');

insert into course values
('C00001','Database Systems',3),
('C00002','C Programming',3),
('C00003','Microeconomics',2),
('C00004','Financial Accounting',3);

insert into enrollment values
('S00001','C00001',8.5),
('S00001','C00002',7.0),
('S00002','C00001',6.5),
('S00003','C00003',7.5),
('S00004','C00004',8.0),
('S00005','C00001',9.0),
('S00006','C00003',6.0),
('S00007','C00004',7.0),
('S00008','C00001',5.5),
('S00008','C00002',6.5);

--  Tạo View View_StudentBasic hiển thị: StudentID, FullName , DeptName. Sau đó truy vấn toàn bộ View_StudentBasic;
create view View_StudentBasic AS 
select s.StudentID, s.FullName, d.DeptName from Student s join department d on s.DeptID = d.DeptID;
select * from View_StudentBasic;

-- Tạo Regular Index cho cột FullName của bảng Student.
create index idx_student_fullname on Student(FullName);

delimiter //
create procedure GetStudentsIT()
begin
select s.StudentID, s.FullName, s.Gender, s.BirthDate, d.DeptName from Student s join Department d on s.DeptID = d.DeptID where d.DeptName = 'Information Technology';
end //

--  Viết Stored Procedure GetStudentsIT
delimiter ;

call GetStudentsIT();
create view View_StudentCountByDept as
select d.DeptName, COUNT(s.StudentID) as TotalStudents from Department d left join Student s on d.DeptID = s.DeptID group by d.DeptName;
 -- Tạo View View_StudentCountByDept hiển thị: DeptName, TotalStudents (số sinh viên mỗi khoa).
select * 
from View_StudentCountByDept 
where TotalStudents = (select MAX(TotalStudents) from View_StudentCountByDept);

delimiter //
create procedure GetTopScoreStudent(
	in p_CourseID char(6)
)
begin 
select s.StudentID, s.FullName, e.Score, c.CourseName
from Enrollment e join Student s on e.StudentID = s.StudentID
join Course c on e.CourseID = c.CourseID
where e.CourseID = p_CourseID
and e.Score = (select MAX(Score) from Enrollment where CourseID = p_CourseID);
end //

delimiter ;
call GetTopScoreStudent('C00001');