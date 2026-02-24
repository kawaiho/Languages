WITH SUB AS
  (
    SELECT          L201D.BUDGET                    AS BUDGET
                  , L201D.BUDGET_NAME               AS BUDGET_NAME
                  , MIN( L201D.STATUS )             AS STATUS
                  , SUM( L202D.BUSINESS_PLAN_SUM )  AS BUSINESS_PLAN_SUM
                  , SUM( L202D.INTERNAL_EXPENSES )  AS INTERNAL_EXPENSES_SUM
                  , SUM( L207D.CHECKED_SUM )        AS DISPLAY_SUM
                  , SUM( L207D.CURR_CHECKED_SUM )   AS CURR_SUM
                  , SUM( L207D.CURR_CHECKED_04M )   AS CURR_04M
                  , SUM( L207D.CURR_CHECKED_05M )   AS CURR_05M
                  , SUM( L207D.CURR_CHECKED_06M )   AS CURR_06M
                  , SUM( L207D.CURR_CHECKED_07M )   AS CURR_07M
                  , SUM( L207D.CURR_CHECKED_08M )   AS CURR_08M
                  , SUM( L207D.CURR_CHECKED_09M )   AS CURR_09M
                  , SUM( L207D.CURR_CHECKED_10M )   AS CURR_10M
                  , SUM( L207D.CURR_CHECKED_11M )   AS CURR_11M
                  , SUM( L207D.CURR_CHECKED_12M )   AS CURR_12M
                  , SUM( L207D.CURR_CHECKED_13M )   AS CURR_13M
                  , SUM( L207D.CURR_CHECKED_14M )   AS CURR_14M
                  , SUM( L207D.CURR_CHECKED_15M )   AS CURR_15M
                  , SUM( L207D.NEXT_CHECKED_SUM )   AS NEXT_SUM
                  , SUM( L207D.NEXT_CHECKED_04M )   AS NEXT_04M
                  , SUM( L207D.NEXT_CHECKED_05M )   AS NEXT_05M
                  , SUM( L207D.NEXT_CHECKED_06M )   AS NEXT_06M
                  , SUM( L207D.NEXT_CHECKED_07M )   AS NEXT_07M
                  , SUM( L207D.NEXT_CHECKED_08M )   AS NEXT_08M
                  , SUM( L207D.NEXT_CHECKED_09M )   AS NEXT_09M
                  , SUM( L207D.NEXT_CHECKED_10M )   AS NEXT_10M
                  , SUM( L207D.NEXT_CHECKED_11M )   AS NEXT_11M
                  , SUM( L207D.NEXT_CHECKED_12M )   AS NEXT_12M
                  , SUM( L207D.NEXT_CHECKED_13M )   AS NEXT_13M
                  , SUM( L207D.NEXT_CHECKED_14M )   AS NEXT_14M
                  , SUM( L207D.NEXT_CHECKED_15M )   AS NEXT_15M
                  , SUM( L207D.NEX2_CHECKED_SUM )   AS NEX2_SUM
                  , SUM( L207D.NEX2_CHECKED_04M )   AS NEX2_04M
                  , SUM( L207D.NEX2_CHECKED_05M )   AS NEX2_05M
                  , SUM( L207D.NEX2_CHECKED_06M )   AS NEX2_06M
                  , SUM( L207D.NEX2_CHECKED_07M )   AS NEX2_07M
                  , SUM( L207D.NEX2_CHECKED_08M )   AS NEX2_08M
                  , SUM( L207D.NEX2_CHECKED_09M )   AS NEX2_09M
                  , SUM( L207D.NEX2_CHECKED_10M )   AS NEX2_10M
                  , SUM( L207D.NEX2_CHECKED_11M )   AS NEX2_11M
                  , SUM( L207D.NEX2_CHECKED_12M )   AS NEX2_12M
                  , SUM( L207D.NEX2_CHECKED_13M )   AS NEX2_13M
                  , SUM( L207D.NEX2_CHECKED_14M )   AS NEX2_14M
                  , SUM( L207D.NEX2_CHECKED_15M )   AS NEX2_15M
    FROM            C_L201D L201D
    INNER JOIN      C_L202D L202D
      ON            L201D.CCN                 = L202D.CCN
                AND L201D.BUSINESS_PLAN_NO    = L202D.BUSINESS_PLAN_NO
                AND L201D.CURRENT_YM          = L202D.PLAN_YM
    INNER JOIN      C_L207D L207D
      ON            L201D.CCN                 = L207D.CCN
                AND L201D.BUSINESS_PLAN_NO    = L207D.BUSINESS_PLAN_NO
                AND L202D.PLAN_YM             = L207D.PLAN_YM
    #JOIN#
    #WHERE#
    GROUP BY        L201D.BUDGET
                  , L201D.BUDGET_NAME
  )
SELECT              SUB.BUDGET                                  AS ROWKEY
                  , SUB.BUDGET_NAME                             AS L201_BUDGET_NAME
                  , SUB.STATUS                                  AS L201_STATUS
                  , A120D.DIV_DTL_NO_NAME                       AS A120_STATUS_NAME
                  , SUB.BUSINESS_PLAN_SUM                       AS L202D_BUSINESS_PLAN_SUM
                  , SUB.INTERNAL_EXPENSES_SUM                   AS L202D_INTERNAL_EXPENSES_SUM
                  , SUB.DISPLAY_SUM                             AS DISPLAY_SUM
                  , SUB.CURR_SUM                                AS CURR_SUM
                  , SUB.CURR_04M                                AS CURR_4M_SUM
                  , SUB.CURR_05M                                AS CURR_5M_SUM
                  , SUB.CURR_06M                                AS CURR_6M_SUM
                  , SUB.CURR_07M                                AS CURR_7M_SUM
                  , SUB.CURR_08M                                AS CURR_8M_SUM
                  , SUB.CURR_09M                                AS CURR_9M_SUM
                  , SUB.CURR_10M                                AS CURR_10M_SUM
                  , SUB.CURR_11M                                AS CURR_11M_SUM
                  , SUB.CURR_12M                                AS CURR_12M_SUM
                  , SUB.CURR_13M                                AS CURR_13M_SUM
                  , SUB.CURR_14M                                AS CURR_14M_SUM
                  , SUB.CURR_15M                                AS CURR_15M_SUM
                  , SUB.CURR_04M + SUB.CURR_05M + SUB.CURR_06M  AS CURR_Q1_SUM
                  , SUB.CURR_07M + SUB.CURR_08M + SUB.CURR_09M  AS CURR_Q2_SUM
                  , SUB.CURR_10M + SUB.CURR_11M + SUB.CURR_12M  AS CURR_Q3_SUM
                  , SUB.CURR_13M + SUB.CURR_14M + SUB.CURR_15M  AS CURR_Q4_SUM
                  , SUB.NEXT_SUM                                AS NEXT_SUM
                  , SUB.NEXT_04M                                AS NEXT_4M_SUM
                  , SUB.NEXT_05M                                AS NEXT_5M_SUM
                  , SUB.NEXT_06M                                AS NEXT_6M_SUM
                  , SUB.NEXT_07M                                AS NEXT_7M_SUM
                  , SUB.NEXT_08M                                AS NEXT_8M_SUM
                  , SUB.NEXT_09M                                AS NEXT_9M_SUM
                  , SUB.NEXT_10M                                AS NEXT_10M_SUM
                  , SUB.NEXT_11M                                AS NEXT_11M_SUM
                  , SUB.NEXT_12M                                AS NEXT_12M_SUM
                  , SUB.NEXT_13M                                AS NEXT_13M_SUM
                  , SUB.NEXT_14M                                AS NEXT_14M_SUM
                  , SUB.NEXT_15M                                AS NEXT_15M_SUM
                  , SUB.NEX2_SUM                                AS NEX2_SUM
                  , SUB.NEX2_04M                                AS NEX2_4M_SUM
                  , SUB.NEX2_05M                                AS NEX2_5M_SUM
                  , SUB.NEX2_06M                                AS NEX2_6M_SUM
                  , SUB.NEX2_07M                                AS NEX2_7M_SUM
                  , SUB.NEX2_08M                                AS NEX2_8M_SUM
                  , SUB.NEX2_09M                                AS NEX2_9M_SUM
                  , SUB.NEX2_10M                                AS NEX2_10M_SUM
                  , SUB.NEX2_11M                                AS NEX2_11M_SUM
                  , SUB.NEX2_12M                                AS NEX2_12M_SUM
                  , SUB.NEX2_13M                                AS NEX2_13M_SUM
                  , SUB.NEX2_14M                                AS NEX2_14M_SUM
                  , SUB.NEX2_15M                                AS NEX2_15M_SUM
FROM                SUB
INNER JOIN          C_A120D A120D
  ON                A120D.CCN         = :ccn
                AND A120D.DIV_NO      = 'L00001'
                AND A120D.DIV_DTL_NO  = SUB.STATUS
ORDER BY            SUB.BUDGET
                  , SUB.STATUS DESC