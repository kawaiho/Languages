SELECT              L210D.CCN
                  , L210D.ASSETS_NO
                  , L210D.REVISION
                  , L210D_MR.M_REVISION AS M_REVISION
FROM                C_L210D L210D
-- 固定資産番号別最新版数
LEFT OUTER JOIN (
                  SELECT    CCN
                          , ASSETS_NO
                          , MAX( REVISION ) AS M_REVISION
                  FROM      C_L210D
                  GROUP BY  CCN, ASSETS_NO
                ) L210D_MR
  ON              L210D.CCN       = L210D_MR.CCN
              AND L210D.ASSETS_NO = L210D_MR.ASSETS_NO
WHERE             L210D.CCN       = :CCN
              AND L210D.ASSETS_NO = :ASSETS_NO
              AND L210D.REVISION  = :REVISION
              #WHERE#