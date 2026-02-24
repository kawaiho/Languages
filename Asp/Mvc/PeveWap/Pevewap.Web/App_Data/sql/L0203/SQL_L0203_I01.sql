INSERT INTO C_L206D (
    CCN
  , APPROVAL_NO
  , APPROVAL_BNO
  , CONTRACT_BUDGET
  , CONTRACT_BUDGET_NAME
  , RUNNING_PLAN_DATE
  , SUBJECT_NAME
  , APPROVED_AMT
  , LOCK_DATE
  , LOCK_TIME
  , INSERT_DTM
  , INSERT_PROGRAM
  , INSERT_ID
  , UPDATE_DTM
  , UPDATE_PROGRAM
  , UPDATE_ID
) VALUES (
    :ccn
  , :approval_no
  , :approval_bno
  , :contract_budget
  , :contract_budget_name
  , TO_DATE( :running_plan_date, 'YYYY/MM/DD' )
  , :subject_name
  , :approved_amt
  , TRUNC( SYSDATE )
  , TO_CHAR( SYSDATE, 'HH24MISS' )
  , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
  , :insert_program
  , :insert_id
  , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
  , :update_program
  , :update_id
)