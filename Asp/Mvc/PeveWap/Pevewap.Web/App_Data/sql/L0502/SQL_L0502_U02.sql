UPDATE
    C_L205D L205D
SET
    L205D.DRAFT_BUDGET		      = :budget
   ,L205D.DRAFT_BUDGET_NAME       = :budget_name
   ,L205D.PRE_DRAFT_BUDGET        = L205D.DRAFT_BUDGET
   ,L205D.PRE_DRAFT_BUDGET_NAME   = L205D.DRAFT_BUDGET_NAME
   ,L205D.LOCK_DATE               = TRUNC(SYSDATE)
   ,L205D.LOCK_TIME               = TO_CHAR(SYSDATE,'HH24MISS')
   ,L205D.UPDATE_DTM              = TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
   ,L205D.UPDATE_PROGRAM          = :screen_id
   ,L205D.UPDATE_ID               = :user_id
WHERE
    L205D.CCN                                               = :ccn
AND L205D.BUSINESS_PLAN_NO                                  = :business_plan_no
AND ( L205D.LOCK_DATE         IS NULL
      OR (TO_CHAR(L205D.LOCK_DATE, 'YYYY/MM/DD') || L205D.LOCK_TIME) <= :lock_datetime)