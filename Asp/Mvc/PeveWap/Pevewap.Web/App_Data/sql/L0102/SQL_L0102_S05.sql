SELECT  COUNT(APPROVAL_NO)  AS CNT 
FROM    C_L205D
WHERE   CCN               = :ccn 
    AND BUSINESS_PLAN_NO  = :business_plan_no