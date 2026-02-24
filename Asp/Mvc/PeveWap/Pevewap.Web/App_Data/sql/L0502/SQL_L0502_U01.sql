UPDATE
    C_L201D L201D
SET
    L201D.BUDGET            = :budget
   ,L201D.BUDGET_NAME       = :budget_name
   ,L201D.PRE_BUDGET        = L201D.BUDGET
   ,L201D.PRE_BUDGET_NAME   = L201D.BUDGET_NAME
   ,L201D.LOCK_DATE         = TRUNC(SYSDATE)
   ,L201D.LOCK_TIME         = TO_CHAR(SYSDATE,'HH24MISS')
   ,L201D.UPDATE_DTM        = TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
   ,L201D.UPDATE_PROGRAM    = :screen_id
   ,L201D.UPDATE_ID         = :user_id
WHERE
    L201D.CCN                                               = :ccn
AND L201D.BUSINESS_PLAN_NO                                  = :business_plan_no
AND ( L201D.LOCK_DATE         IS NULL
      OR (TO_CHAR(L201D.LOCK_DATE, 'YYYY/MM/DD') || L201D.LOCK_TIME) <= :lock_datetime)