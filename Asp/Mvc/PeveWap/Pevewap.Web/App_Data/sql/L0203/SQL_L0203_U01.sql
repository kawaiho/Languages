UPDATE    C_L206D L206
SET       L206.CONTRACT_BUDGET      = :contract_budget
        , L206.CONTRACT_BUDGET_NAME = :contract_budget_name
        , L206.SUBJECT_NAME         = :subject_name
        , L206.RUNNING_PLAN_DATE    = TO_DATE( :running_plan_date, 'YYYY/MM/DD' )
        , L206.APPROVED_AMT         = :approved_amt
        , L206.LOCK_DATE            = TRUNC( SYSDATE )
        , L206.LOCK_TIME            = TO_CHAR( SYSDATE, 'HH24MISS' )
        , L206.UPDATE_DTM           = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
        , L206.UPDATE_PROGRAM       = :update_program
        , L206.UPDATE_ID            = :update_id
WHERE     L206.CCN                  = :ccn
      AND L206.APPROVAL_NO          = :approval_no
      AND L206.APPROVAL_BNO         = :approval_bno
      AND (
                L206.LOCK_DATE IS NULL
            OR  ( TO_CHAR( L206.LOCK_DATE, 'YYYY/MM/DD' ) || L206.LOCK_TIME ) <= :lock_datetime
          )