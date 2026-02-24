SELECT    C_L202D.FILE_NAME       AS  FILE_NAME
        , C_L202D.FILE_CONTENTS   AS  FILE_CONTENTS
FROM      C_L202D
WHERE     C_L202D.CCN               = :ccn
      AND C_L202D.BUSINESS_PLAN_NO  = :business_plan_no
      AND C_L202D.PLAN_YM           = :plan_ym
      AND C_L202D.FILE_NAME         = :filename