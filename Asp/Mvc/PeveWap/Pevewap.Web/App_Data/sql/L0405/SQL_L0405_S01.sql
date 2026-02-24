SELECT    ASSETS_NO                     AS C_L210D_ASSETS_NO
        , REVISION                      AS C_L210D_REVISION
        , ASSETS_NAME                   AS C_L210D_ASSETS_NAME
        , REMARKS                       AS C_L210D_REMARKS
        , APPROVAL_NO                   AS C_L210D_APPROVAL_NO
        , APPROVAL_BNO                  AS C_L210D_APPROVAL_BNO
        , CASE EXPENSES_FLAG
            WHEN 'Y' THEN '○'
            ELSE          '×'
          END                           AS C_L210D_EXPENSES_FLAG
        , PLAN_BUMON_CODE               AS C_L210D_PLAN_BUMON_CODE
        , PLAN_BUMON_NAME               AS C_L210D_PLAN_BUMON_NAME
        , ASSETS_NO || REVISION         AS ASSETS_NO_LINK
FROM      C_L210D