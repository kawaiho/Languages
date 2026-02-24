WITH SUB AS
  (
    SELECT      1                                                     AS REC_NO
              , C_L202D.PLAN_YM                                       AS PLAN_YM
              , NVL(C_L202D.INTERNAL_EXPENSES,0)                      AS INTERNAL_EXPENSES
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_04M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_04M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_04M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_04M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_04M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_05M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_05M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_05M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_05M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_05M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_06M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_06M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_06M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_06M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_06M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_07M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_07M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_07M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_07M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_07M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_08M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_08M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_08M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_08M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_08M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_09M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_09M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_09M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_09M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_09M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_10M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_10M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_10M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_10M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_10M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_11M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_11M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_11M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_11M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_11M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_12M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_12M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_12M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_12M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_12M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_13M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_13M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_13M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_13M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_13M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_14M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_14M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_14M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_14M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_14M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_15M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_15M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_15M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_15M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_15M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_04M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_04M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_04M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_04M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_05M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_05M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_05M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_05M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_06M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_06M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_06M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_06M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_07M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_07M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_07M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_07M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_08M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_08M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_08M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_08M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_09M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_09M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_09M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_09M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_10M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_10M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_10M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_10M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_11M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_11M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_11M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_11M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_12M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_12M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_12M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_12M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_13M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_13M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_13M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_13M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_14M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_14M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_14M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_14M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_15M ,0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_15M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_15M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_15M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_04M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_04M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_04M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_05M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_05M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_05M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_06M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_06M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_06M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_07M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_07M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_07M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_08M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_08M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_08M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_09M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_09M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_09M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_10M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_10M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_10M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_11M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_11M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_11M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_12M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_12M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_12M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_13M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_13M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_13M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_14M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_14M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_14M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_15M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_15M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_15M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_04M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_04M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_05M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_05M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_06M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_06M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_07M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_07M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_08M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_08M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_09M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_09M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_10M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_10M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_11M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_11M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_12M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_12M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_13M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_13M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_14M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_14M
              , CASE :roll_first
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_15M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_15M
    FROM        C_L201D
    LEFT JOIN   C_L202D
      ON        C_L201D.CCN              = C_L202D.CCN
            AND C_L201D.BUSINESS_PLAN_NO = C_L202D.BUSINESS_PLAN_NO
            AND C_L201D.FIRST_YM         = C_L202D.PLAN_YM
    WHERE       C_L201D.CCN              = :ccn
            AND C_L201D.BUSINESS_PLAN_NO = :business_plan_no
    UNION ALL
    SELECT      2                                                     AS REC_NO
              , C_L202D.PLAN_YM                                       AS PLAN_YM
              , NVL( C_L202D.INTERNAL_EXPENSES, 0 )                   AS INTERNAL_EXPENSES
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_04M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_04M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_04M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_04M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_04M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_05M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_05M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_05M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_05M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_05M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_06M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_06M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_06M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_06M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_06M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_07M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_07M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_07M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_07M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_07M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_08M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_08M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_08M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_08M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_08M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_09M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_09M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_09M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_09M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_09M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_10M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_10M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_10M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_10M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_10M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_11M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_11M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_11M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_11M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_11M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_12M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_12M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_12M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_12M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_12M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_13M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_13M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_13M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_13M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_13M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_14M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_14M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_14M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_14M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_14M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.PREV_PLAN_15M, 0 )
                  WHEN '1' THEN NVL( C_L202D.CURR_PLAN_15M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEXT_PLAN_15M, 0 )
                  WHEN '3' THEN NVL( C_L202D.NEX2_PLAN_15M, 0 )
                  ELSE 0
                  END                                                 AS PREV_PLAN_15M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_04M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_04M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_04M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_04M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_05M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_05M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_05M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_05M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_06M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_06M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_06M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_06M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_07M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_07M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_07M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_07M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_08M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_08M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_08M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_08M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_09M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_09M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_09M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_09M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_10M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_10M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_10M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_10M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_11M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_11M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_11M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_11M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_12M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_12M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_12M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_12M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_13M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_13M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_13M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_13M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_14M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_14M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_14M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_14M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.CURR_PLAN_15M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEXT_PLAN_15M, 0 )
                  WHEN '2' THEN NVL( C_L202D.NEX2_PLAN_15M, 0 )
                  ELSE 0
                  END                                                 AS CURR_PLAN_15M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_04M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_04M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_04M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_05M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_05M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_05M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_06M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_06M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_06M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_07M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_07M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_07M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_08M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_08M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_08M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_09M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_09M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_09M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_10M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_10M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_10M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_11M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_11M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_11M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_12M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_12M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_12M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_13M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_13M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_13M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_14M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_14M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_14M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEXT_PLAN_15M, 0 )
                  WHEN '1' THEN NVL( C_L202D.NEX2_PLAN_15M, 0 )
                  ELSE 0
                  END                                                 AS NEXT_PLAN_15M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_04M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_04M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_05M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_05M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_06M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_06M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_07M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_07M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_08M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_08M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_09M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_09M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_10M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_10M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_11M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_11M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_12M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_12M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_13M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_13M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_14M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_14M
              , CASE :roll_compare
                  WHEN '0' THEN NVL( C_L202D.NEX2_PLAN_15M, 0 )
                  ELSE 0
                  END                                                 AS NEX2_PLAN_15M
    FROM        C_L201D
    LEFT JOIN   C_L202D
      ON        C_L201D.CCN               = C_L202D.CCN
            AND C_L201D.BUSINESS_PLAN_NO  = C_L202D.BUSINESS_PLAN_NO
            AND C_L202D.PLAN_YM           = :plan_ym
    WHERE       C_L201D.CCN               = :ccn
            AND C_L201D.BUSINESS_PLAN_NO  = :business_plan_no
    UNION ALL
    SELECT      3                                                     AS REC_NO
              , C_L202D.PLAN_YM                                       AS PLAN_YM
              , NVL( C_L202D.INTERNAL_EXPENSES, 0 )                   AS INTERNAL_EXPENSES
              , NVL( C_L202D.PREV_PLAN_04M, 0 )                       AS PREV_PLAN_04M
              , NVL( C_L202D.PREV_PLAN_05M, 0 )                       AS PREV_PLAN_05M
              , NVL( C_L202D.PREV_PLAN_06M, 0 )                       AS PREV_PLAN_06M
              , NVL( C_L202D.PREV_PLAN_07M, 0 )                       AS PREV_PLAN_07M
              , NVL( C_L202D.PREV_PLAN_08M, 0 )                       AS PREV_PLAN_08M
              , NVL( C_L202D.PREV_PLAN_09M, 0 )                       AS PREV_PLAN_09M
              , NVL( C_L202D.PREV_PLAN_10M, 0 )                       AS PREV_PLAN_10M
              , NVL( C_L202D.PREV_PLAN_11M, 0 )                       AS PREV_PLAN_11M
              , NVL( C_L202D.PREV_PLAN_12M, 0 )                       AS PREV_PLAN_12M
              , NVL( C_L202D.PREV_PLAN_13M, 0 )                       AS PREV_PLAN_13M
              , NVL( C_L202D.PREV_PLAN_14M, 0 )                       AS PREV_PLAN_14M
              , NVL( C_L202D.PREV_PLAN_15M, 0 )                       AS PREV_PLAN_15M
              , NVL( C_L202D.CURR_PLAN_04M, 0 )                       AS CURR_PLAN_04M
              , NVL( C_L202D.CURR_PLAN_05M, 0 )                       AS CURR_PLAN_05M
              , NVL( C_L202D.CURR_PLAN_06M, 0 )                       AS CURR_PLAN_06M
              , NVL( C_L202D.CURR_PLAN_07M, 0 )                       AS CURR_PLAN_07M
              , NVL( C_L202D.CURR_PLAN_08M, 0 )                       AS CURR_PLAN_08M
              , NVL( C_L202D.CURR_PLAN_09M, 0 )                       AS CURR_PLAN_09M
              , NVL( C_L202D.CURR_PLAN_10M, 0 )                       AS CURR_PLAN_10M
              , NVL( C_L202D.CURR_PLAN_11M, 0 )                       AS CURR_PLAN_11M
              , NVL( C_L202D.CURR_PLAN_12M, 0 )                       AS CURR_PLAN_12M
              , NVL( C_L202D.CURR_PLAN_13M, 0 )                       AS CURR_PLAN_13M
              , NVL( C_L202D.CURR_PLAN_14M, 0 )                       AS CURR_PLAN_14M
              , NVL( C_L202D.CURR_PLAN_15M, 0 )                       AS CURR_PLAN_15M
              , NVL( C_L202D.NEXT_PLAN_04M, 0 )                       AS NEXT_PLAN_04M
              , NVL( C_L202D.NEXT_PLAN_05M, 0 )                       AS NEXT_PLAN_05M
              , NVL( C_L202D.NEXT_PLAN_06M, 0 )                       AS NEXT_PLAN_06M
              , NVL( C_L202D.NEXT_PLAN_07M, 0 )                       AS NEXT_PLAN_07M
              , NVL( C_L202D.NEXT_PLAN_08M, 0 )                       AS NEXT_PLAN_08M
              , NVL( C_L202D.NEXT_PLAN_09M, 0 )                       AS NEXT_PLAN_09M
              , NVL( C_L202D.NEXT_PLAN_10M, 0 )                       AS NEXT_PLAN_10M
              , NVL( C_L202D.NEXT_PLAN_11M, 0 )                       AS NEXT_PLAN_11M
              , NVL( C_L202D.NEXT_PLAN_12M, 0 )                       AS NEXT_PLAN_12M
              , NVL( C_L202D.NEXT_PLAN_13M, 0 )                       AS NEXT_PLAN_13M
              , NVL( C_L202D.NEXT_PLAN_14M, 0 )                       AS NEXT_PLAN_14M
              , NVL( C_L202D.NEXT_PLAN_15M, 0 )                       AS NEXT_PLAN_15M
              , NVL( C_L202D.NEX2_PLAN_04M, 0 )                       AS NEX2_PLAN_04M
              , NVL( C_L202D.NEX2_PLAN_05M, 0 )                       AS NEX2_PLAN_05M
              , NVL( C_L202D.NEX2_PLAN_06M, 0 )                       AS NEX2_PLAN_06M
              , NVL( C_L202D.NEX2_PLAN_07M, 0 )                       AS NEX2_PLAN_07M
              , NVL( C_L202D.NEX2_PLAN_08M, 0 )                       AS NEX2_PLAN_08M
              , NVL( C_L202D.NEX2_PLAN_09M, 0 )                       AS NEX2_PLAN_09M
              , NVL( C_L202D.NEX2_PLAN_10M, 0 )                       AS NEX2_PLAN_10M
              , NVL( C_L202D.NEX2_PLAN_11M, 0 )                       AS NEX2_PLAN_11M
              , NVL( C_L202D.NEX2_PLAN_12M, 0 )                       AS NEX2_PLAN_12M
              , NVL( C_L202D.NEX2_PLAN_13M, 0 )                       AS NEX2_PLAN_13M
              , NVL( C_L202D.NEX2_PLAN_14M, 0 )                       AS NEX2_PLAN_14M
              , NVL( C_L202D.NEX2_PLAN_15M, 0 )                       AS NEX2_PLAN_15M
    FROM        C_L201D
    LEFT JOIN   C_L202D
      ON        C_L201D.CCN               = C_L202D.CCN
            AND C_L201D.BUSINESS_PLAN_NO  = C_L202D.BUSINESS_PLAN_NO
            AND C_L201D.CURRENT_YM        = C_L202D.PLAN_YM
    WHERE       C_L201D.CCN               = :ccn
            AND C_L201D.BUSINESS_PLAN_NO  = :business_plan_no
    UNION ALL
    SELECT      4                                                     AS REC_NO
              , C_L207D.PLAN_YM                                       AS PLAN_YM
              , NULL                                                  AS INTERNAL_EXPENSES
              , NVL( C_L207D.PREV_CHECKED_04M, 0 )                    AS PREV_PLAN_04M
              , NVL( C_L207D.PREV_CHECKED_05M, 0 )                    AS PREV_PLAN_05M
              , NVL( C_L207D.PREV_CHECKED_06M, 0 )                    AS PREV_PLAN_06M
              , NVL( C_L207D.PREV_CHECKED_07M, 0 )                    AS PREV_PLAN_07M
              , NVL( C_L207D.PREV_CHECKED_08M, 0 )                    AS PREV_PLAN_08M
              , NVL( C_L207D.PREV_CHECKED_09M, 0 )                    AS PREV_PLAN_09M
              , NVL( C_L207D.PREV_CHECKED_10M, 0 )                    AS PREV_PLAN_10M
              , NVL( C_L207D.PREV_CHECKED_11M, 0 )                    AS PREV_PLAN_11M
              , NVL( C_L207D.PREV_CHECKED_12M, 0 )                    AS PREV_PLAN_12M
              , NVL( C_L207D.PREV_CHECKED_13M, 0 )                    AS PREV_PLAN_13M
              , NVL( C_L207D.PREV_CHECKED_14M, 0 )                    AS PREV_PLAN_14M
              , NVL( C_L207D.PREV_CHECKED_15M, 0 )                    AS PREV_PLAN_15M
              , NVL( C_L207D.CURR_CHECKED_04M, 0 )                    AS CURR_PLAN_04M
              , NVL( C_L207D.CURR_CHECKED_05M, 0 )                    AS CURR_PLAN_05M
              , NVL( C_L207D.CURR_CHECKED_06M, 0 )                    AS CURR_PLAN_06M
              , NVL( C_L207D.CURR_CHECKED_07M, 0 )                    AS CURR_PLAN_07M
              , NVL( C_L207D.CURR_CHECKED_08M, 0 )                    AS CURR_PLAN_08M
              , NVL( C_L207D.CURR_CHECKED_09M, 0 )                    AS CURR_PLAN_09M
              , NVL( C_L207D.CURR_CHECKED_10M, 0 )                    AS CURR_PLAN_10M
              , NVL( C_L207D.CURR_CHECKED_11M, 0 )                    AS CURR_PLAN_11M
              , NVL( C_L207D.CURR_CHECKED_12M, 0 )                    AS CURR_PLAN_12M
              , NVL( C_L207D.CURR_CHECKED_13M, 0 )                    AS CURR_PLAN_13M
              , NVL( C_L207D.CURR_CHECKED_14M, 0 )                    AS CURR_PLAN_14M
              , NVL( C_L207D.CURR_CHECKED_15M, 0 )                    AS CURR_PLAN_15M
              , NVL( C_L207D.NEXT_CHECKED_04M, 0 )                    AS NEXT_PLAN_04M
              , NVL( C_L207D.NEXT_CHECKED_05M, 0 )                    AS NEXT_PLAN_05M
              , NVL( C_L207D.NEXT_CHECKED_06M, 0 )                    AS NEXT_PLAN_06M
              , NVL( C_L207D.NEXT_CHECKED_07M, 0 )                    AS NEXT_PLAN_07M
              , NVL( C_L207D.NEXT_CHECKED_08M, 0 )                    AS NEXT_PLAN_08M
              , NVL( C_L207D.NEXT_CHECKED_09M, 0 )                    AS NEXT_PLAN_09M
              , NVL( C_L207D.NEXT_CHECKED_10M, 0 )                    AS NEXT_PLAN_10M
              , NVL( C_L207D.NEXT_CHECKED_11M, 0 )                    AS NEXT_PLAN_11M
              , NVL( C_L207D.NEXT_CHECKED_12M, 0 )                    AS NEXT_PLAN_12M
              , NVL( C_L207D.NEXT_CHECKED_13M, 0 )                    AS NEXT_PLAN_13M
              , NVL( C_L207D.NEXT_CHECKED_14M, 0 )                    AS NEXT_PLAN_14M
              , NVL( C_L207D.NEXT_CHECKED_15M, 0 )                    AS NEXT_PLAN_15M
              , NVL( C_L207D.NEX2_CHECKED_04M, 0 )                    AS NEX2_PLAN_04M
              , NVL( C_L207D.NEX2_CHECKED_05M, 0 )                    AS NEX2_PLAN_05M
              , NVL( C_L207D.NEX2_CHECKED_06M, 0 )                    AS NEX2_PLAN_06M
              , NVL( C_L207D.NEX2_CHECKED_07M, 0 )                    AS NEX2_PLAN_07M
              , NVL( C_L207D.NEX2_CHECKED_08M, 0 )                    AS NEX2_PLAN_08M
              , NVL( C_L207D.NEX2_CHECKED_09M, 0 )                    AS NEX2_PLAN_09M
              , NVL( C_L207D.NEX2_CHECKED_10M, 0 )                    AS NEX2_PLAN_10M
              , NVL( C_L207D.NEX2_CHECKED_11M, 0 )                    AS NEX2_PLAN_11M
              , NVL( C_L207D.NEX2_CHECKED_12M, 0 )                    AS NEX2_PLAN_12M
              , NVL( C_L207D.NEX2_CHECKED_13M, 0 )                    AS NEX2_PLAN_13M
              , NVL( C_L207D.NEX2_CHECKED_14M, 0 )                    AS NEX2_PLAN_14M
              , NVL( C_L207D.NEX2_CHECKED_15M, 0 )                    AS NEX2_PLAN_15M
    FROM        C_L201D
    LEFT JOIN   C_L207D
      ON        C_L201D.CCN               = C_L207D.CCN
            AND C_L201D.BUSINESS_PLAN_NO  = C_L207D.BUSINESS_PLAN_NO
            AND C_L201D.CURRENT_YM        = C_L207D.PLAN_YM
    WHERE       C_L201D.CCN               = :ccn
            AND C_L201D.BUSINESS_PLAN_NO  = :business_plan_no
    UNION ALL
    SELECT      5                                                                     AS REC_NO
              , C_L207D.PLAN_YM                                                       AS PLAN_YM
              , NULL                                                                  AS INTERNAL_EXPENSES
              , NVL( C_L202D.PREV_PLAN_04M, 0 ) - NVL( C_L207D.PREV_CHECKED_04M, 0 )  AS PREV_PLAN_04M
              , NVL( C_L202D.PREV_PLAN_05M, 0 ) - NVL( C_L207D.PREV_CHECKED_05M, 0 )  AS PREV_PLAN_05M
              , NVL( C_L202D.PREV_PLAN_06M, 0 ) - NVL( C_L207D.PREV_CHECKED_06M, 0 )  AS PREV_PLAN_06M
              , NVL( C_L202D.PREV_PLAN_07M, 0 ) - NVL( C_L207D.PREV_CHECKED_07M, 0 )  AS PREV_PLAN_07M
              , NVL( C_L202D.PREV_PLAN_08M, 0 ) - NVL( C_L207D.PREV_CHECKED_08M, 0 )  AS PREV_PLAN_08M
              , NVL( C_L202D.PREV_PLAN_09M, 0 ) - NVL( C_L207D.PREV_CHECKED_09M, 0 )  AS PREV_PLAN_09M
              , NVL( C_L202D.PREV_PLAN_10M, 0 ) - NVL( C_L207D.PREV_CHECKED_10M, 0 )  AS PREV_PLAN_10M
              , NVL( C_L202D.PREV_PLAN_11M, 0 ) - NVL( C_L207D.PREV_CHECKED_11M, 0 )  AS PREV_PLAN_11M
              , NVL( C_L202D.PREV_PLAN_12M, 0 ) - NVL( C_L207D.PREV_CHECKED_12M, 0 )  AS PREV_PLAN_12M
              , NVL( C_L202D.PREV_PLAN_13M, 0 ) - NVL( C_L207D.PREV_CHECKED_13M, 0 )  AS PREV_PLAN_13M
              , NVL( C_L202D.PREV_PLAN_14M, 0 ) - NVL( C_L207D.PREV_CHECKED_14M, 0 )  AS PREV_PLAN_14M
              , NVL( C_L202D.PREV_PLAN_15M, 0 ) - NVL( C_L207D.PREV_CHECKED_15M, 0 )  AS PREV_PLAN_15M
              , NVL( C_L202D.CURR_PLAN_04M, 0 ) - NVL( C_L207D.CURR_CHECKED_04M, 0 )  AS CURR_PLAN_04M
              , NVL( C_L202D.CURR_PLAN_05M, 0 ) - NVL( C_L207D.CURR_CHECKED_05M, 0 )  AS CURR_PLAN_05M
              , NVL( C_L202D.CURR_PLAN_06M, 0 ) - NVL( C_L207D.CURR_CHECKED_06M, 0 )  AS CURR_PLAN_06M
              , NVL( C_L202D.CURR_PLAN_07M, 0 ) - NVL( C_L207D.CURR_CHECKED_07M, 0 )  AS CURR_PLAN_07M
              , NVL( C_L202D.CURR_PLAN_08M, 0 ) - NVL( C_L207D.CURR_CHECKED_08M, 0 )  AS CURR_PLAN_08M
              , NVL( C_L202D.CURR_PLAN_09M, 0 ) - NVL( C_L207D.CURR_CHECKED_09M, 0 )  AS CURR_PLAN_09M
              , NVL( C_L202D.CURR_PLAN_10M, 0 ) - NVL( C_L207D.CURR_CHECKED_10M, 0 )  AS CURR_PLAN_10M
              , NVL( C_L202D.CURR_PLAN_11M, 0 ) - NVL( C_L207D.CURR_CHECKED_11M, 0 )  AS CURR_PLAN_11M
              , NVL( C_L202D.CURR_PLAN_12M, 0 ) - NVL( C_L207D.CURR_CHECKED_12M, 0 )  AS CURR_PLAN_12M
              , NVL( C_L202D.CURR_PLAN_13M, 0 ) - NVL( C_L207D.CURR_CHECKED_13M, 0 )  AS CURR_PLAN_13M
              , NVL( C_L202D.CURR_PLAN_14M, 0 ) - NVL( C_L207D.CURR_CHECKED_14M, 0 )  AS CURR_PLAN_14M
              , NVL( C_L202D.CURR_PLAN_15M, 0 ) - NVL( C_L207D.CURR_CHECKED_15M, 0 )  AS CURR_PLAN_15M
              , NVL( C_L202D.NEXT_PLAN_04M, 0 ) - NVL( C_L207D.NEXT_CHECKED_04M, 0 )  AS NEXT_PLAN_04M
              , NVL( C_L202D.NEXT_PLAN_05M, 0 ) - NVL( C_L207D.NEXT_CHECKED_05M, 0 )  AS NEXT_PLAN_05M
              , NVL( C_L202D.NEXT_PLAN_06M, 0 ) - NVL( C_L207D.NEXT_CHECKED_06M, 0 )  AS NEXT_PLAN_06M
              , NVL( C_L202D.NEXT_PLAN_07M, 0 ) - NVL( C_L207D.NEXT_CHECKED_07M, 0 )  AS NEXT_PLAN_07M
              , NVL( C_L202D.NEXT_PLAN_08M, 0 ) - NVL( C_L207D.NEXT_CHECKED_08M, 0 )  AS NEXT_PLAN_08M
              , NVL( C_L202D.NEXT_PLAN_09M, 0 ) - NVL( C_L207D.NEXT_CHECKED_09M, 0 )  AS NEXT_PLAN_09M
              , NVL( C_L202D.NEXT_PLAN_10M, 0 ) - NVL( C_L207D.NEXT_CHECKED_10M, 0 )  AS NEXT_PLAN_10M
              , NVL( C_L202D.NEXT_PLAN_11M, 0 ) - NVL( C_L207D.NEXT_CHECKED_11M, 0 )  AS NEXT_PLAN_11M
              , NVL( C_L202D.NEXT_PLAN_12M, 0 ) - NVL( C_L207D.NEXT_CHECKED_12M, 0 )  AS NEXT_PLAN_12M
              , NVL( C_L202D.NEXT_PLAN_13M, 0 ) - NVL( C_L207D.NEXT_CHECKED_13M, 0 )  AS NEXT_PLAN_13M
              , NVL( C_L202D.NEXT_PLAN_14M, 0 ) - NVL( C_L207D.NEXT_CHECKED_14M, 0 )  AS NEXT_PLAN_14M
              , NVL( C_L202D.NEXT_PLAN_15M, 0 ) - NVL( C_L207D.NEXT_CHECKED_15M, 0 )  AS NEXT_PLAN_15M
              , NVL( C_L202D.NEX2_PLAN_04M, 0 ) - NVL( C_L207D.NEX2_CHECKED_04M, 0 )  AS NEX2_PLAN_04M
              , NVL( C_L202D.NEX2_PLAN_05M, 0 ) - NVL( C_L207D.NEX2_CHECKED_05M, 0 )  AS NEX2_PLAN_05M
              , NVL( C_L202D.NEX2_PLAN_06M, 0 ) - NVL( C_L207D.NEX2_CHECKED_06M, 0 )  AS NEX2_PLAN_06M
              , NVL( C_L202D.NEX2_PLAN_07M, 0 ) - NVL( C_L207D.NEX2_CHECKED_07M, 0 )  AS NEX2_PLAN_07M
              , NVL( C_L202D.NEX2_PLAN_08M, 0 ) - NVL( C_L207D.NEX2_CHECKED_08M, 0 )  AS NEX2_PLAN_08M
              , NVL( C_L202D.NEX2_PLAN_09M, 0 ) - NVL( C_L207D.NEX2_CHECKED_09M, 0 )  AS NEX2_PLAN_09M
              , NVL( C_L202D.NEX2_PLAN_10M, 0 ) - NVL( C_L207D.NEX2_CHECKED_10M, 0 )  AS NEX2_PLAN_10M
              , NVL( C_L202D.NEX2_PLAN_11M, 0 ) - NVL( C_L207D.NEX2_CHECKED_11M, 0 )  AS NEX2_PLAN_11M
              , NVL( C_L202D.NEX2_PLAN_12M, 0 ) - NVL( C_L207D.NEX2_CHECKED_12M, 0 )  AS NEX2_PLAN_12M
              , NVL( C_L202D.NEX2_PLAN_13M, 0 ) - NVL( C_L207D.NEX2_CHECKED_13M, 0 )  AS NEX2_PLAN_13M
              , NVL( C_L202D.NEX2_PLAN_14M, 0 ) - NVL( C_L207D.NEX2_CHECKED_14M, 0 )  AS NEX2_PLAN_14M
              , NVL( C_L202D.NEX2_PLAN_15M, 0 ) - NVL( C_L207D.NEX2_CHECKED_15M, 0 )  AS NEX2_PLAN_15M
    FROM        C_L201D
    LEFT JOIN   C_L202D
      ON        C_L201D.CCN               = C_L202D.CCN
            AND C_L201D.BUSINESS_PLAN_NO  = C_L202D.BUSINESS_PLAN_NO
            AND C_L201D.CURRENT_YM        = C_L202D.PLAN_YM
    LEFT JOIN   C_L207D
      ON        C_L201D.CCN               = C_L207D.CCN
            AND C_L201D.BUSINESS_PLAN_NO  = C_L207D.BUSINESS_PLAN_NO
            AND C_L201D.CURRENT_YM        = C_L207D.PLAN_YM
    WHERE       C_L201D.CCN               = :ccn
            AND C_L201D.BUSINESS_PLAN_NO  = :business_plan_no
  )
SELECT          ROWNUM
              , SUB.REC_NO                                            AS REC_NO
              , SUB.PLAN_YM                                           AS PLAN_YM
              , ''                                                    AS ROW_TITLE
              , SUB.INTERNAL_EXPENSES                                 AS INTERNAL_EXPENSES
              , SUB.PREV_PLAN_04M                                     AS PREV_PLAN_04M
              , SUB.PREV_PLAN_05M                                     AS PREV_PLAN_05M
              , SUB.PREV_PLAN_06M                                     AS PREV_PLAN_06M
              , SUB.PREV_PLAN_07M                                     AS PREV_PLAN_07M
              , SUB.PREV_PLAN_08M                                     AS PREV_PLAN_08M
              , SUB.PREV_PLAN_09M                                     AS PREV_PLAN_09M
              , SUB.PREV_PLAN_10M                                     AS PREV_PLAN_10M
              , SUB.PREV_PLAN_11M                                     AS PREV_PLAN_11M
              , SUB.PREV_PLAN_12M                                     AS PREV_PLAN_12M
              , SUB.PREV_PLAN_13M                                     AS PREV_PLAN_13M
              , SUB.PREV_PLAN_14M                                     AS PREV_PLAN_14M
              , SUB.PREV_PLAN_15M                                     AS PREV_PLAN_15M
              , SUB.CURR_PLAN_04M                                     AS CURR_PLAN_04M
              , SUB.CURR_PLAN_05M                                     AS CURR_PLAN_05M
              , SUB.CURR_PLAN_06M                                     AS CURR_PLAN_06M
              , SUB.CURR_PLAN_07M                                     AS CURR_PLAN_07M
              , SUB.CURR_PLAN_08M                                     AS CURR_PLAN_08M
              , SUB.CURR_PLAN_09M                                     AS CURR_PLAN_09M
              , SUB.CURR_PLAN_10M                                     AS CURR_PLAN_10M
              , SUB.CURR_PLAN_11M                                     AS CURR_PLAN_11M
              , SUB.CURR_PLAN_12M                                     AS CURR_PLAN_12M
              , SUB.CURR_PLAN_13M                                     AS CURR_PLAN_13M
              , SUB.CURR_PLAN_14M                                     AS CURR_PLAN_14M
              , SUB.CURR_PLAN_15M                                     AS CURR_PLAN_15M
              , SUB.NEXT_PLAN_04M                                     AS NEXT_PLAN_04M
              , SUB.NEXT_PLAN_05M                                     AS NEXT_PLAN_05M
              , SUB.NEXT_PLAN_06M                                     AS NEXT_PLAN_06M
              , SUB.NEXT_PLAN_07M                                     AS NEXT_PLAN_07M
              , SUB.NEXT_PLAN_08M                                     AS NEXT_PLAN_08M
              , SUB.NEXT_PLAN_09M                                     AS NEXT_PLAN_09M
              , SUB.NEXT_PLAN_10M                                     AS NEXT_PLAN_10M
              , SUB.NEXT_PLAN_11M                                     AS NEXT_PLAN_11M
              , SUB.NEXT_PLAN_12M                                     AS NEXT_PLAN_12M
              , SUB.NEXT_PLAN_13M                                     AS NEXT_PLAN_13M
              , SUB.NEXT_PLAN_14M                                     AS NEXT_PLAN_14M
              , SUB.NEXT_PLAN_15M                                     AS NEXT_PLAN_15M
              , SUB.NEX2_PLAN_04M                                     AS NEX2_PLAN_04M
              , SUB.NEX2_PLAN_05M                                     AS NEX2_PLAN_05M
              , SUB.NEX2_PLAN_06M                                     AS NEX2_PLAN_06M
              , SUB.NEX2_PLAN_07M                                     AS NEX2_PLAN_07M
              , SUB.NEX2_PLAN_08M                                     AS NEX2_PLAN_08M
              , SUB.NEX2_PLAN_09M                                     AS NEX2_PLAN_09M
              , SUB.NEX2_PLAN_10M                                     AS NEX2_PLAN_10M
              , SUB.NEX2_PLAN_11M                                     AS NEX2_PLAN_11M
              , SUB.NEX2_PLAN_12M                                     AS NEX2_PLAN_12M
              , SUB.NEX2_PLAN_13M                                     AS NEX2_PLAN_13M
              , SUB.NEX2_PLAN_14M                                     AS NEX2_PLAN_14M
              , SUB.NEX2_PLAN_15M                                     AS NEX2_PLAN_15M
FROM            SUB
ORDER BY        SUB.REC_NO