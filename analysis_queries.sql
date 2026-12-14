-- PROJECT: Gym Membership Management & Analysis (MySQL 8.0)
USE gym_project;
-- Fixed "today" so results stay the same. Use CURDATE() for live data.
SET @today = DATE '2026-12-14';

-- ========== BASICS ==========
-- Q1. Show all member names and join dates.
SELECT member_name, join_date FROM members;

-- Q2. Members who joined in 2026.
SELECT member_name, join_date FROM members WHERE join_date >= '2026-01-01' ORDER BY join_date;

-- Q3. Members whose names start with 'A'.
SELECT * FROM members WHERE member_name LIKE 'A%';

-- Q4. Plans costing more than 3000.
SELECT plan_name, price FROM plans WHERE price > 3000 ORDER BY price DESC;

-- Q5. Trainers earning between 28000 and 35000.
SELECT trainer_name, salary FROM trainers WHERE salary BETWEEN 28000 AND 35000;

-- ========== AGGREGATION ==========
-- Q6. Number of members in each branch.
SELECT b.branch_name, COUNT(m.member_id) AS total_members
FROM branches b LEFT JOIN members m ON m.branch_id = b.branch_id
GROUP BY b.branch_id, b.branch_name;

-- Q7. Members by gender.
SELECT gender, COUNT(*) AS total FROM members GROUP BY gender;

-- Q8. Total revenue collected.
SELECT SUM(amount) AS total_revenue FROM payments WHERE payment_status = 'Paid';

-- Q9. Revenue by payment method.
SELECT payment_method, COUNT(*) AS payments, SUM(amount) AS revenue
FROM payments WHERE payment_status = 'Paid'
GROUP BY payment_method ORDER BY revenue DESC;

-- Q10. Average trainer salary by specialization.
SELECT specialization, ROUND(AVG(salary), 2) AS avg_salary FROM trainers GROUP BY specialization;

-- Q11. Branches with more than 5 members.
SELECT branch_id, COUNT(*) AS total_members FROM members
GROUP BY branch_id HAVING COUNT(*) > 5;

-- ========== JOINS ==========
-- Q12. Each member with their branch and trainer.
SELECT m.member_name, b.branch_name, COALESCE(t.trainer_name, 'No trainer') AS trainer
FROM members m
JOIN branches b ON b.branch_id = m.branch_id
LEFT JOIN trainers t ON t.trainer_id = m.trainer_id;

-- Q13. Active memberships today.
SELECT m.member_name, p.plan_name, s.end_date
FROM memberships s
JOIN members m ON m.member_id = s.member_id
JOIN plans p ON p.plan_id = s.plan_id
WHERE @today BETWEEN s.start_date AND s.end_date
ORDER BY s.end_date;

-- Q14. Memberships expiring in the next 30 days and not yet renewed.
SELECT m.member_name, m.email, MAX(s.end_date) AS expires_on
FROM members m JOIN memberships s ON s.member_id = m.member_id
GROUP BY m.member_id, m.member_name, m.email
HAVING MAX(s.end_date) BETWEEN @today AND @today + INTERVAL 30 DAY
ORDER BY expires_on;

-- Q15. Lapsed members (latest membership has ended).
SELECT m.member_name, MAX(s.end_date) AS expired_on
FROM members m JOIN memberships s ON s.member_id = m.member_id
GROUP BY m.member_id, m.member_name
HAVING MAX(s.end_date) < @today;

-- Q16. Revenue by plan.
SELECT p.plan_name, COUNT(*) AS sold, SUM(pay.amount) AS revenue
FROM plans p
JOIN memberships s ON s.plan_id = p.plan_id
JOIN payments pay ON pay.membership_id = s.membership_id
WHERE pay.payment_status = 'Paid'
GROUP BY p.plan_id, p.plan_name ORDER BY revenue DESC;

-- Q17. Revenue by branch.
SELECT b.branch_name, SUM(pay.amount) AS revenue
FROM branches b
JOIN members m ON m.branch_id = b.branch_id
JOIN memberships s ON s.member_id = m.member_id
JOIN payments pay ON pay.membership_id = s.membership_id
WHERE pay.payment_status = 'Paid'
GROUP BY b.branch_id, b.branch_name ORDER BY revenue DESC;

-- Q18. Pending or failed payments to follow up.
SELECT m.member_name, pay.amount, pay.payment_date, pay.payment_status
FROM payments pay
JOIN memberships s ON s.membership_id = pay.membership_id
JOIN members m ON m.member_id = s.member_id
WHERE pay.payment_status <> 'Paid';

-- Q19. Number of members assigned to each trainer.
SELECT t.trainer_name, COUNT(m.member_id) AS members_assigned
FROM trainers t LEFT JOIN members m ON m.trainer_id = t.trainer_id
GROUP BY t.trainer_id, t.trainer_name ORDER BY members_assigned DESC;

-- ========== ATTENDANCE ==========
-- Q20. Top 5 most regular members.
SELECT m.member_name, COUNT(*) AS visits
FROM attendance a JOIN members m ON m.member_id = a.member_id
GROUP BY m.member_id, m.member_name ORDER BY visits DESC, m.member_name LIMIT 5;

-- Q21. Peak check-in hours.
SELECT HOUR(check_in) AS hour_of_day, COUNT(*) AS visits
FROM attendance GROUP BY HOUR(check_in) ORDER BY visits DESC;

-- Q22. Average workout duration (minutes) per member.
SELECT m.member_name,
       ROUND(AVG(TIME_TO_SEC(TIMEDIFF(a.check_out, a.check_in)) / 60), 1) AS avg_minutes
FROM attendance a JOIN members m ON m.member_id = a.member_id
GROUP BY m.member_id, m.member_name ORDER BY avg_minutes DESC;

-- Q23. Members with no visit in the last 30 days but an active membership.
SELECT m.member_name
FROM members m
WHERE EXISTS (SELECT 1 FROM memberships s WHERE s.member_id = m.member_id
              AND @today BETWEEN s.start_date AND s.end_date)
  AND NOT EXISTS (SELECT 1 FROM attendance a WHERE a.member_id = m.member_id
                  AND a.visit_date > @today - INTERVAL 30 DAY);

-- ========== SUBQUERIES, CTEs, WINDOW FUNCTIONS ==========
-- Q24. Trainers earning above the average salary.
SELECT trainer_name, salary FROM trainers
WHERE salary > (SELECT AVG(salary) FROM trainers);

-- Q25. Members who paid more than the average member.
WITH spend AS (
    SELECT s.member_id, SUM(p.amount) AS total
    FROM memberships s JOIN payments p ON p.membership_id = s.membership_id
    WHERE p.payment_status = 'Paid' GROUP BY s.member_id
)
SELECT m.member_name, spend.total
FROM spend JOIN members m ON m.member_id = spend.member_id
WHERE spend.total > (SELECT AVG(total) FROM spend)
ORDER BY spend.total DESC;

-- Q26. Monthly revenue with a running total.
WITH monthly AS (
    SELECT DATE_FORMAT(payment_date, '%Y-%m') AS month, SUM(amount) AS revenue
    FROM payments WHERE payment_status = 'Paid'
    GROUP BY DATE_FORMAT(payment_date, '%Y-%m')
)
SELECT month, revenue, SUM(revenue) OVER (ORDER BY month) AS running_total
FROM monthly ORDER BY month;

-- Q27. Rank members by visits within each branch.
SELECT b.branch_name, m.member_name, COUNT(a.attendance_id) AS visits,
       RANK() OVER (PARTITION BY b.branch_id ORDER BY COUNT(a.attendance_id) DESC) AS branch_rank
FROM members m
JOIN branches b ON b.branch_id = m.branch_id
LEFT JOIN attendance a ON a.member_id = m.member_id
GROUP BY b.branch_id, b.branch_name, m.member_id, m.member_name;

-- Q28. Renewal count for each member.
SELECT m.member_name, COUNT(*) - 1 AS renewals
FROM members m JOIN memberships s ON s.member_id = m.member_id
GROUP BY m.member_id, m.member_name ORDER BY renewals DESC;

-- Q29. Label members by visit frequency.
SELECT m.member_name, COUNT(a.attendance_id) AS visits,
       CASE WHEN COUNT(a.attendance_id) >= 14 THEN 'Regular'
            WHEN COUNT(a.attendance_id) >= 8 THEN 'Occasional'
            ELSE 'Rare' END AS category
FROM members m LEFT JOIN attendance a ON a.member_id = m.member_id
GROUP BY m.member_id, m.member_name;

-- Q30. Create a reusable view of each member's current status.
CREATE OR REPLACE VIEW member_status AS
SELECT m.member_id, m.member_name, MAX(s.end_date) AS valid_until,
       IF(MAX(s.end_date) >= DATE '2026-12-14', 'Active', 'Expired') AS status
FROM members m JOIN memberships s ON s.member_id = m.member_id
GROUP BY m.member_id, m.member_name;

SELECT status, COUNT(*) AS members FROM member_status GROUP BY status;
