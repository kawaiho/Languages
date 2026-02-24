WITH SUB AS
  (
    SELECT        1                                                   AS REC_NO
                , C_L202D.PLAN_YM                                     AS PLAN_YM
                , NVL( C_L202D.BUSINESS_PLAN_SUM, 0 )                 AS BUSINESS_PLAN_SUM
                , NVL( C_L202D.INTERNAL_EXPENSES, 0 )                 AS INTERNAL_EXPENSES
                , CASE :roll_first
                    WHEN '0' THEN NVL( C_L202D.PAST_PLAN_SUM, 0 )
                    WHEN '1' THEN NVL( C_L202D.PAST_PLAN_SUM, 0 ) + NVL( C_L202D.PREV_PLAN_SUM, 0 )
                    WHEN '2' THEN NVL( C_L202D.PAST_PLAN_SUM, 0 ) + NVL( C_L202D.PREV_PLAN_SUM, 0 ) + NVL( C_L202D.CURR_PLAN_SUM, 0 )
                    WHEN '3' THEN NVL( C_L202D.PAST_PLAN_SUM, 0 ) + NVL( C_L202D.PREV_PLAN_SUM, 0 ) + NVL( C_L202D.CURR_PLAN_SUM, 0 ) + NVL( C_L202D.NEXT_PLAN_SUM, 0 )
                    ELSE          NVL( C_L202D.PAST_PLAN_SUM, 0 ) + NVL( C_L202D.PREV_PLAN_SUM, 0 ) + NVL( C_L202D.CURR_PLAN_SUM, 0 ) + NVL( C_L202D.NEXT_PLAN_SUM, 0 ) + NVL( C_L202D.NEX2_PLAN_SUM, 0 )
                    END                                               AS PAST_PLAN_SUM
                , CASE :roll_first
                    WHEN '0' THEN NVL( C_L202D.PREV_PLAN_SUM, 0 )
                    WHEN '1' THEN NVL( C_L202D.CURR_PLAN_SUM, 0 )
                    WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_SUM, 0 )
                    WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_SUM, 0 )
                    ELSE 0
                    END                                               AS PREV_PLAN_SUM
                , CASE :roll_first
                    WHEN '0' THEN NVL( C_L202D.CURR_PLAN_SUM, 0 )
                    WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_SUM, 0 )
                    WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_SUM, 0 )
                    ELSE 0
                    END                                               AS CURR_PLAN_SUM
                , CASE :roll_first
                    WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_SUM, 0 )
                    WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_SUM, 0 )
                    ELSE 0
                    END                                               AS NEXT_PLAN_SUM
                , CASE :roll_first
                    WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_SUM, 0 )
                    ELSE 0
                    END                                               AS NEX2_PLAN_SUM
                , C_L202D.FILE_NAME                                   AS FILE_NAME
                , ''                                                  AS LOCK_DATE
                , ''                                                  AS LOCK_TIME
    FROM          C_L201D
    LEFT JOIN     C_L202D
      ON          C_L201D.CCN               = C_L202D.CCN
              AND C_L201D.BUSINESS_PLAN_NO  = C_L202D.BUSINESS_PLAN_NO
              AND C_L201D.FIRST_YM          = C_L202D.PLAN_YM
    WHERE         C_L201D.CCN               = :ccn
              AND C_L201D.BUSINESS_PLAN_NO  = :business_plan_no
    UNION ALL
    SELECT        2                                                   AS REC_NO
                , C_L202D.PLAN_YM                                     AS PLAN_YM
                , NVL( C_L202D.BUSINESS_PLAN_SUM, 0 )                 AS BUSINESS_PLAN_SUM
                , NVL( C_L202D.INTERNAL_EXPENSES, 0 )                 AS INTERNAL_EXPENSES
                , CASE :roll_compare
                    WHEN '0' THEN NVL( C_L202D.PAST_PLAN_SUM, 0 )
                    WHEN '1' THEN NVL( C_L202D.PAST_PLAN_SUM, 0 ) + NVL( C_L202D.PREV_PLAN_SUM, 0 )
                    WHEN '2' THEN NVL( C_L202D.PAST_PLAN_SUM, 0 ) + NVL( C_L202D.PREV_PLAN_SUM, 0 ) + NVL( C_L202D.CURR_PLAN_SUM, 0 )
                    WHEN '3' THEN NVL( C_L202D.PAST_PLAN_SUM, 0 ) + NVL( C_L202D.PREV_PLAN_SUM, 0 ) + NVL( C_L202D.CURR_PLAN_SUM, 0 ) + NVL( C_L202D.NEXT_PLAN_SUM, 0 )
                    ELSE          NVL( C_L202D.PAST_PLAN_SUM, 0 ) + NVL( C_L202D.PREV_PLAN_SUM, 0 ) + NVL( C_L202D.CURR_PLAN_SUM, 0 ) + NVL( C_L202D.NEXT_PLAN_SUM, 0 ) + NVL( C_L202D.NEX2_PLAN_SUM, 0 )
                    END                                               AS PAST_PLAN_SUM
                , CASE :roll_compare
                    WHEN '0' THEN NVL( C_L202D.PREV_PLAN_SUM, 0 )
                    WHEN '1' THEN NVL( C_L202D.CURR_PLAN_SUM, 0 )
                    WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_SUM, 0 )
                    WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_SUM, 0 )
                    ELSE  0
                    END                                               AS PREV_PLAN_SUM
                , CASE :roll_compare
                    WHEN '0' THEN NVL( C_L202D.CURR_PLAN_SUM, 0 )
                    WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_SUM, 0 )
                    WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_SUM, 0 )
                    ELSE  0
                    END                                               AS CURR_PLAN_SUM
                , CASE :roll_compare
                    WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_SUM, 0 )
                    WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_SUM, 0 )
                    ELSE 0
                    END                                               AS NEXT_PLAN_SUM
                , CASE :roll_compare
                    WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_SUM, 0 )
                    ELSE 0
                    END                                               AS NEX2_PLAN_SUM
                , C_L202D.FILE_NAME                                   AS FILE_NAME
                , ''                                                  AS LOCK_DATE
                , ''                                                  AS LOCK_TIME
    FROM          C_L201D
    LEFT JOIN     C_L202D
      ON          C_L201D.CCN               = C_L202D.CCN
              AND C_L201D.BUSINESS_PLAN_NO  = C_L202D.BUSINESS_PLAN_NO
              AND C_L201D.BUSINESS_PLAN_NO  = C_L202D.BUSINESS_PLAN_NO
              AND C_L202D.PLAN_YM           = :plan_ym
    WHERE         C_L201D.CCN               = :ccn
              AND C_L201D.BUSINESS_PLAN_NO  = :business_plan_no
    UNION ALL
    SELECT        3                                                   AS REC_NO
                , C_L202D.PLAN_YM                                     AS PLAN_YM
                , NVL( C_L202D.BUSINESS_PLAN_SUM, 0 )                 AS BUSINESS_PLAN_SUM
                , NVL( C_L202D.INTERNAL_EXPENSES, 0 )                 AS INTERNAL_EXPENSES
                , NVL( C_L202D.PAST_PLAN_SUM, 0 )                     AS PAST_PLAN_SUM
                , NVL( C_L202D.PREV_PLAN_SUM, 0 )                     AS PREV_PLAN_SUM
                , NVL( C_L202D.CURR_PLAN_SUM, 0 )                     AS CURR_PLAN_SUM
                , NVL( C_L202D.NEXT_PLAN_SUM, 0 )                     AS NEXT_PLAN_SUM
                , NVL( C_L202D.NEX2_PLAN_SUM, 0 )                     AS NEX2_PLAN_SUM
                , C_L202D.FILE_NAME                                   AS FILE_NAME
                , TO_CHAR( C_L202D.LOCK_DATE, 'YYYY/MM/DD' )          AS LOCK_DATE
                , C_L202D.LOCK_TIME                                   AS LOCK_TIME	
    FROM          C_L201D
    LEFT JOIN     C_L202D
      ON          C_L201D.CCN               = C_L202D.CCN
              AND C_L201D.BUSINESS_PLAN_NO  = C_L202D.BUSINESS_PLAN_NO
              AND C_L201D.CURRENT_YM        = C_L202D.PLAN_YM
    WHERE         C_L201D.CCN               = :ccn
              AND C_L201D.BUSINESS_PLAN_NO  = :business_plan_no
    UNION ALL
    SELECT        4                                                   AS REC_NO
                , C_L207D.PLAN_YM                                     AS PLAN_YM
                , NVL( C_L207D.CHECKED_SUM, 0 )                       AS BUSINESS_PLAN_SUM
                , NULL                                                AS INTERNAL_EXPENSES
                , NVL( C_L207D.PAST_CHECKED_SUM, 0 )                  AS PAST_PLAN_SUM
                , NVL( C_L207D.PREV_CHECKED_SUM, 0 )                  AS PREV_PLAN_SUM
                , NVL( C_L207D.CURR_CHECKED_SUM, 0 )                  AS CURR_PLAN_SUM
                , NVL( C_L207D.NEXT_CHECKED_SUM, 0 )                  AS NEXT_PLAN_SUM
                , NVL( C_L207D.NEX2_CHECKED_SUM, 0 )                  AS NEX2_PLAN_SUM
                , ''                                                  AS FILE_NAME
                , ''                                                  AS LOCK_DATE
                , ''                                                  AS LOCK_TIME
    FROM          C_L201D
    LEFT JOIN     C_L207D
      ON          C_L201D.CCN               = C_L207D.CCN
              AND C_L201D.BUSINESS_PLAN_NO  = C_L207D.BUSINESS_PLAN_NO
              AND C_L201D.CURRENT_YM        = C_L207D.PLAN_YM
    WHERE         C_L201D.CCN               = :ccn
              AND C_L201D.BUSINESS_PLAN_NO  = :business_plan_no
    UNION ALL
    SELECT        5                                                                     AS REC_NO
                , C_L207D.PLAN_YM                                                       AS PLAN_YM
                , NVL( C_L202D.BUSINESS_PLAN_SUM, 0 ) - NVL( C_L207D.CHECKED_SUM, 0 )   AS BUSINESS_PLAN_SUM
                , NULL                                                                  AS INTERNAL_EXPENSES
                , NVL( C_L202D.PAST_PLAN_SUM, 0 ) - NVL( C_L207D.PAST_CHECKED_SUM, 0 )  AS PAST_PLAN_SUM
                , NVL( C_L202D.PREV_PLAN_SUM, 0 ) - NVL( C_L207D.PREV_CHECKED_SUM, 0 )  AS PREV_PLAN_SUM
                , NVL( C_L202D.CURR_PLAN_SUM, 0 ) - NVL( C_L207D.CURR_CHECKED_SUM, 0 )  AS CURR_PLAN_SUM
                , NVL( C_L202D.NEXT_PLAN_SUM, 0 ) - NVL( C_L207D.NEXT_CHECKED_SUM, 0 )  AS NEXT_PLAN_SUM
                , NVL( C_L202D.NEX2_PLAN_SUM, 0 ) - NVL( C_L207D.NEX2_CHECKED_SUM, 0 )  AS NEX2_PLAN_SUM
                , ''                                                                    AS FILE_NAME
                , ''                                                                    AS LOCK_DATE
                , ''                                                                    AS LOCK_TIME
    FROM          C_L201D
    LEFT JOIN     C_L202D
      ON          C_L201D.CCN               = C_L202D.CCN
              AND C_L201D.BUSINESS_PLAN_NO  = C_L202D.BUSINESS_PLAN_NO
              AND C_L201D.CURRENT_YM        = C_L202D.PLAN_YM
    LEFT JOIN     C_L207D
      ON          C_L201D.CCN               = C_L207D.CCN
              AND C_L201D.BUSINESS_PLAN_NO  = C_L207D.BUSINESS_PLAN_NO
              AND C_L201D.CURRENT_YM        = C_L207D.PLAN_YM
    WHERE         C_L201D.CCN               = :ccn
              AND C_L201D.BUSINESS_PLAN_NO  = :business_plan_no
  )
SELECT    ROWNUM
        , REC_NO
        , SUB.PLAN_YM
        , SUB.BUSINESS_PLAN_SUM
        , SUB.INTERNAL_EXPENSES
        , SUB.PAST_PLAN_SUM
        , SUB.PREV_PLAN_SUM
        , SUB.CURR_PLAN_SUM
        , SUB.NEXT_PLAN_SUM
        , SUB.NEX2_PLAN_SUM
        , SUB.FILE_NAME
        , SUB.LOCK_DATE
        , SUB.LOCK_TIME
FROM      SUB
ORDER BY  SUB.REC_NO