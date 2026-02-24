SELECT                  C_L302D.ORDER_NUM
                      , C_L302D.CHECKED_AMT
                      , DIV_SUM.DIVIDED_AMT_SUM
FROM                    C_L302D
INNER JOIN  (
              SELECT      C_L209D.CCN
                        , C_L209D.PO_NUM
                        , SUM( C_L209D.DIVIDED_AMT ) AS DIVIDED_AMT_SUM
              FROM        C_L209D
              GROUP BY    C_L209D.CCN
                        , C_L209D.PO_NUM
            ) DIV_SUM
  ON          C_L302D.CCN       = DIV_SUM.CCN
          AND C_L302D.ORDER_NUM = DIV_SUM.PO_NUM
INNER JOIN    C_L209D
  ON          C_L302D.CCN       = C_L209D.CCN
          AND C_L302D.ORDER_NUM = C_L209D.PO_NUM
INNER JOIN    C_L210D
  ON          C_L210D.CCN       = C_L209D.CCN
          AND C_L210D.ASSETS_NO = C_L209D.ASSETS_NO
          AND C_L210D.REVISION  = C_L209D.REVISION
          AND C_L210D.CCN       = :CCN
          AND C_L210D.ASSETS_NO = :ASSETS_NO
          AND C_L210D.REVISION  = :REVISION
          AND C_L210D.STATUS    = :STATUS
WHERE         -- 検収金額を超える振分金額
              C_L302D.CHECKED_AMT < DIV_SUM.DIVIDED_AMT_SUM
              #WHERE#