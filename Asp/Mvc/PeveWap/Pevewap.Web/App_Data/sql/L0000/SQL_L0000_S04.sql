SELECT    BAT_TYPE
        , CURRENT_VALUE
        , EFFEND_DATE
        , RESULT
        , RUN_USER
        , RUNNING_FLAG
        , RUNNING_USER
        , CYCLE
FROM      C_L211D
WHERE     CCN = :ccn