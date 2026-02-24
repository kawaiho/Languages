SELECT      T1.DEP_CODE
FROM        (
              SELECT DISTINCT USE_MST_ACC_DEP.DEP_CODE
              FROM            USE_MST_ACC_DEP
                                START WITH USE_MST_ACC_DEP.DEP_CODE
                                IN  (
                                      #BUDGET_LIST#
                                    )
              CONNECT BY NOCYCLE PRIOR USE_MST_ACC_DEP.DEP_CODE = USE_MST_ACC_DEP.P_DEP_CODE
            ) T1
INNER JOIN  USE_MST_CHARGE_01_A
  ON        T1.DEP_CODE = USE_MST_CHARGE_01_A.CODE