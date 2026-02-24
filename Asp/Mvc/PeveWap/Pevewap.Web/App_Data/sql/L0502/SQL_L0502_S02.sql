SELECT
    T1.BUDGET
   ,T1.BUDGET_NAME
FROM
    (
    SELECT
        BUDGET
       ,BUDGET_NAME
    FROM
        C_L201D
    WHERE
        CCN = :ccn
    GROUP BY
        BUDGET
       ,BUDGET_NAME
    ) T1
WHERE T1.BUDGET = :budget
ORDER BY
    T1.BUDGET
   ,T1.BUDGET_NAME
