SELECT
    ROWNUM
   ,DEP_CODE AS ROWKEY
   ,P_DEP_CODE
   ,S_DEP_CODE
   ,DEP_NAME
   ,START_DATE
   ,END_DATE
FROM
    (
    SELECT
        T3.BUDGET                           AS DEP_CODE
       ,T1.P_DEP_CODE
       ,T1.S_DEP_CODE
       ,T3.BUDGET_NAME                      AS DEP_NAME
       ,TO_CHAR(T1.START_DATE,'YYYY/MM/DD') AS START_DATE
       ,TO_CHAR(T1.END_DATE,'YYYY/MM/DD')   AS END_DATE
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
        ) T3
        LEFT JOIN
        (
        SELECT
            YEAR
           ,DEP_CODE
           ,DEP_NAME
           ,P_DEP_CODE
           ,S_DEP_CODE
           ,START_DATE
           ,END_DATE
        FROM
            USE_MST_ACC_DEP
        WHERE
            YEAR = :current_y
        ) T1 ON
            T3.BUDGET = T1.DEP_CODE
        LEFT JOIN
        USE_MST_ACC_DEP T2 ON
            T1.YEAR       = T2.YEAR
        AND T1.S_DEP_CODE = T2.DEP_CODE
    #WHERE#
    ORDER BY
        T3.BUDGET
       ,T1.P_DEP_CODE
       ,T1.S_DEP_CODE
    )
