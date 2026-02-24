------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：TOPICS後工程かんばん発行IF
-- 　　英名（実名）：C_S504D
--                                   2018/04/12(Thu) 18:03:16
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S504D_BACK AS SELECT * FROM C_S504D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S504D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S504D (
    CCN                             VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 会社コード
    JOB_NO                          VARCHAR2(10) DEFAULT ' '  NOT NULL ,    -- TOPICS送受信管理NO
    FILE_NAME                       VARCHAR2(60) DEFAULT ' '  NOT NULL ,    -- ファイル名
    RECORD_SEQ                      NUMBER(4) DEFAULT 0  NOT NULL ,         -- 明細番号
    KAN_SELF                        VARCHAR2(5) DEFAULT ' ' ,               -- かんSELF
    KAN_REVISION                    VARCHAR2(1) DEFAULT ' ' ,               -- かん改訂
    VEN_OFFICE                      VARCHAR2(1) DEFAULT ' ' ,               -- 工場コード
    VENDOR                          VARCHAR2(5) DEFAULT ' ' ,               -- 仕入先
    FACTORY_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 仕入先工区
    RECV                            VARCHAR2(2) DEFAULT ' ' ,               -- 受入
    SHIP_LOC                        VARCHAR2(3) DEFAULT ' ' ,               -- 出荷場
    UNIF_NUM                        VARCHAR2(4) DEFAULT ' ' ,               -- 背番号
    ITEM                            VARCHAR2(20) DEFAULT ' ' ,              -- 品番
    DELV_DATE                       VARCHAR2(8) DEFAULT ' ' ,               -- 納入日
    DELV_NUM                        VARCHAR2(2) DEFAULT ' ' ,               -- 納入便
    ORDER_DELV_NO                   VARCHAR2(5) DEFAULT ' ' ,               -- 発注納番
    DELV                            VARCHAR2(4) DEFAULT ' ' ,               -- 納入先
    DELV_VEN_OFFICE                 VARCHAR2(1) DEFAULT ' ' ,               -- 納入先工区
    BUDGET_GROUP                    VARCHAR2(8) DEFAULT ' ' ,               -- 予算単位
    BUDGET_GROUP_NAME               VARCHAR2(4) DEFAULT ' ' ,               -- ライン名
    ISSUE_DATE                      VARCHAR2(8) DEFAULT ' ' ,               -- EDI発行日
    ORDER_DATE                      VARCHAR2(8) DEFAULT ' ' ,               -- 発注日
    ORDERER_COMPANY                 VARCHAR2(10) DEFAULT ' ' ,              -- EDI発注者企業コード
    ORDERER_VEN_OFFICE              VARCHAR2(5) DEFAULT ' ' ,               -- EDI発注者事業所コード
    SELLER_COMPANY                  VARCHAR2(10) DEFAULT ' ' ,              -- EDI受注者企業コード
    SELLER_VEN_OFFICE               VARCHAR2(5) DEFAULT ' ' ,               -- EDI受注者事業所コード
    ORG_COMPANY                     VARCHAR2(10) DEFAULT ' ' ,              -- EDI発注元企業コード
    ORG_VEN_OFFICE                  VARCHAR2(5) DEFAULT ' ' ,               -- EDI発注元工区コード
    DEST_COMPANY                    VARCHAR2(10) DEFAULT ' ' ,              -- EDI納入先企業コード
    DEST_VEN_OFFICE                 VARCHAR2(5) DEFAULT ' ' ,               -- EDI納入先工区コード
    DEST_DELV_LOC                   VARCHAR2(5) DEFAULT ' ' ,               -- EDI納入場所
    SRC_COMPANY                     VARCHAR2(10) DEFAULT ' ' ,              -- EDI出荷元企業コード
    SRC_VEN_OFFICE                  VARCHAR2(5) DEFAULT ' ' ,               -- EDI出荷元工区コード
    SRC_SHIP_LOC                    VARCHAR2(5) DEFAULT ' ' ,               -- EDI出荷場所
    ORG_COMPANY_NAME                VARCHAR2(20) DEFAULT ' ' ,              -- EDI発注元企業名称
    ORG_VEN_OFFICE_NAME             VARCHAR2(12) DEFAULT ' ' ,              -- EDI発注元工場名称
    DEST_COMPANY_NAME               VARCHAR2(20) DEFAULT ' ' ,              -- EDI納入先企業名称
    DEST_VEN_OFFICE_NAME            VARCHAR2(12) DEFAULT ' ' ,              -- EDI納入先工場名称
    SRC_COMPANY_NAME                VARCHAR2(20) DEFAULT ' ' ,              -- EDI出荷元企業名称
    SRC_VEN_OFFICE_NAME             VARCHAR2(12) DEFAULT ' ' ,              -- EDI出荷元工場名称
    SRC_SHIP_LOC_NAME               VARCHAR2(12) DEFAULT ' ' ,              -- EDI出荷場所名称
    EDI_ITEM                        VARCHAR2(25) DEFAULT ' ' ,              -- EDI表示用品番
    EDI_UNIF_NUM                    VARCHAR2(10) DEFAULT ' ' ,              -- EDI背番号
    ACM_QTY                         VARCHAR2(8) DEFAULT ' ' ,               -- EDI収容数
    ITEM_NAME                       VARCHAR2(30) DEFAULT ' ' ,              -- EDI品名
    SUPPLY_PROCESS                  VARCHAR2(10) DEFAULT ' ' ,              -- EDI供給工程
    SLIP_DIV                        VARCHAR2(2) DEFAULT ' ' ,               -- EDI帳票区分
    APPL_DIV                        VARCHAR2(1) DEFAULT ' ' ,               -- EDI適用業務区分
    REGULAR_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- EDI定期不定期区分
    REGULAR_DIV_NAME                VARCHAR2(12) DEFAULT ' ' ,              -- EDI定期不定期区分名
    EDI_DELV_DATE                   VARCHAR2(8) DEFAULT ' ' ,               -- EDI納入日
    EDI_DELV_TIME                   VARCHAR2(4) DEFAULT ' ' ,               -- EDI納入指示時刻
    EDI_DELV_NUM                    VARCHAR2(2) DEFAULT ' ' ,               -- EDI納入便
    TRAN_ID                         VARCHAR2(10) DEFAULT ' ' ,              -- EDI輸送識別
    DELV_REQ_NO                     VARCHAR2(17) DEFAULT ' ' ,              -- EDI納入指示明細
    FRACTION_COMMENT                VARCHAR2(4) DEFAULT ' ' ,               -- EDI端数コメント
    KAN_BNO                         VARCHAR2(17) DEFAULT ' ' ,              -- EDIかん枝番
    CUT_DIV                         VARCHAR2(1) DEFAULT ' ' ,               -- EDI打切区分
    CUT_DIV_COMMENT                 VARCHAR2(8) DEFAULT ' ' ,               -- EDI打切コメント
    EDI_AFTER_AREA4                 VARCHAR2(100) DEFAULT ' ' ,             -- EDI後工程エリア４
    ITEM_SEQ                        VARCHAR2(4) DEFAULT ' ' ,               -- EDI品番単位連番
    ITEM_TOTAL_QTY                  VARCHAR2(4) DEFAULT ' ' ,               -- EDI品番単位総枚数
    DELV_SEQ                        VARCHAR2(4) DEFAULT ' ' ,               -- EDI納番単位連番
    DELV_TOTAL_QTY                  VARCHAR2(4) DEFAULT ' ' ,               -- EDI納番単位総枚数
    AFTER_PROCESS_11                VARCHAR2(4) DEFAULT ' ' ,               -- 後工程エリア１－１
    AFTER_PROCESS_21                VARCHAR2(18) DEFAULT ' ' ,              -- 後工程エリア２－１
    AFTER_PROCESS_22                VARCHAR2(18) DEFAULT ' ' ,              -- 後工程エリア２－２
    AFTER_PROCESS_23                VARCHAR2(18) DEFAULT ' ' ,              -- 後工程エリア２－３
    AFTER_PROCESS_31                VARCHAR2(16) DEFAULT ' ' ,              -- 後工程エリア３－１
    AFTER_PROCESS_32                VARCHAR2(10) DEFAULT ' ' ,              -- 後工程エリア３－２
    AFTER_PROCESS_33                VARCHAR2(16) DEFAULT ' ' ,              -- 後工程エリア３－３
    AFTER_PROCESS_34                VARCHAR2(10) DEFAULT ' ' ,              -- 後工程エリア３－４
    AFTER_PROCESS_35                VARCHAR2(16) DEFAULT ' ' ,              -- 後工程エリア３－５
    AFTER_PROCESS_36                VARCHAR2(10) DEFAULT ' ' ,              -- 後工程エリア３－６
    FREE_SPACE                      VARCHAR2(95) DEFAULT ' ' ,              -- あき
    RESULT_CD                       VARCHAR2(4) DEFAULT ' ' ,               -- 処理結果コード
    MESSAGE_CD                      VARCHAR2(50) DEFAULT ' ' ,              -- メッセージコード
    USER_ALPHA1                     VARCHAR2(10) DEFAULT ' ' ,              -- ユーザ英字１
    USER_ALPHA2                     VARCHAR2(20) DEFAULT ' ' ,              -- ユーザ英字２
    USER_ALPHA3                     VARCHAR2(30) DEFAULT ' ' ,              -- ユーザ英字３
    USER_NUM1                       NUMBER(11,4) DEFAULT 0 ,                -- ユーザ数字１
    USER_NUM2                       NUMBER(13,4) DEFAULT 0 ,                -- ユーザ数字２
    USER_NUM3                       NUMBER(15,4) DEFAULT 0 ,                -- ユーザ数字３
    USER_DATE                       DATE ,                                  -- ユーザ日付
    USER_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- ユーザ時間
    LOCK_DATE                       DATE ,                                  -- タイムスタンプ日付
    LOCK_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- タイムスタンプ時刻
    INSERT_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ登録日時
    INSERT_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ登録元プログラム
    INSERT_ID                       VARCHAR2(20) DEFAULT ' ' ,              -- データ登録元リソース
    UPDATE_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ更新日時
    UPDATE_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ更新元プログラム
    UPDATE_ID                       VARCHAR2(20) DEFAULT ' ' )              -- データ更新元リソース
    PCTFREE 10 PCTUSED 40
    TABLESPACE DATA1
    STORAGE ( INITIAL 58252K NEXT 5826K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S504D IS 'TOPICS後工程かんばん発行IF';

COMMENT ON COLUMN C_S504D.CCN IS '会社コード';
COMMENT ON COLUMN C_S504D.JOB_NO IS 'TOPICS送受信管理NO';
COMMENT ON COLUMN C_S504D.FILE_NAME IS 'ファイル名';
COMMENT ON COLUMN C_S504D.RECORD_SEQ IS '明細番号';
COMMENT ON COLUMN C_S504D.KAN_SELF IS 'かんSELF';
COMMENT ON COLUMN C_S504D.KAN_REVISION IS 'かん改訂';
COMMENT ON COLUMN C_S504D.VEN_OFFICE IS '工場コード';
COMMENT ON COLUMN C_S504D.VENDOR IS '仕入先';
COMMENT ON COLUMN C_S504D.FACTORY_DIV IS '仕入先工区';
COMMENT ON COLUMN C_S504D.RECV IS '受入';
COMMENT ON COLUMN C_S504D.SHIP_LOC IS '出荷場';
COMMENT ON COLUMN C_S504D.UNIF_NUM IS '背番号';
COMMENT ON COLUMN C_S504D.ITEM IS '品番';
COMMENT ON COLUMN C_S504D.DELV_DATE IS '納入日';
COMMENT ON COLUMN C_S504D.DELV_NUM IS '納入便';
COMMENT ON COLUMN C_S504D.ORDER_DELV_NO IS '発注納番';
COMMENT ON COLUMN C_S504D.DELV IS '納入先';
COMMENT ON COLUMN C_S504D.DELV_VEN_OFFICE IS '納入先工区';
COMMENT ON COLUMN C_S504D.BUDGET_GROUP IS '予算単位';
COMMENT ON COLUMN C_S504D.BUDGET_GROUP_NAME IS 'ライン名';
COMMENT ON COLUMN C_S504D.ISSUE_DATE IS 'EDI発行日';
COMMENT ON COLUMN C_S504D.ORDER_DATE IS '発注日';
COMMENT ON COLUMN C_S504D.ORDERER_COMPANY IS 'EDI発注者企業コード';
COMMENT ON COLUMN C_S504D.ORDERER_VEN_OFFICE IS 'EDI発注者事業所コード';
COMMENT ON COLUMN C_S504D.SELLER_COMPANY IS 'EDI受注者企業コード';
COMMENT ON COLUMN C_S504D.SELLER_VEN_OFFICE IS 'EDI受注者事業所コード';
COMMENT ON COLUMN C_S504D.ORG_COMPANY IS 'EDI発注元企業コード';
COMMENT ON COLUMN C_S504D.ORG_VEN_OFFICE IS 'EDI発注元工区コード';
COMMENT ON COLUMN C_S504D.DEST_COMPANY IS 'EDI納入先企業コード';
COMMENT ON COLUMN C_S504D.DEST_VEN_OFFICE IS 'EDI納入先工区コード';
COMMENT ON COLUMN C_S504D.DEST_DELV_LOC IS 'EDI納入場所';
COMMENT ON COLUMN C_S504D.SRC_COMPANY IS 'EDI出荷元企業コード';
COMMENT ON COLUMN C_S504D.SRC_VEN_OFFICE IS 'EDI出荷元工区コード';
COMMENT ON COLUMN C_S504D.SRC_SHIP_LOC IS 'EDI出荷場所';
COMMENT ON COLUMN C_S504D.ORG_COMPANY_NAME IS 'EDI発注元企業名称';
COMMENT ON COLUMN C_S504D.ORG_VEN_OFFICE_NAME IS 'EDI発注元工場名称';
COMMENT ON COLUMN C_S504D.DEST_COMPANY_NAME IS 'EDI納入先企業名称';
COMMENT ON COLUMN C_S504D.DEST_VEN_OFFICE_NAME IS 'EDI納入先工場名称';
COMMENT ON COLUMN C_S504D.SRC_COMPANY_NAME IS 'EDI出荷元企業名称';
COMMENT ON COLUMN C_S504D.SRC_VEN_OFFICE_NAME IS 'EDI出荷元工場名称';
COMMENT ON COLUMN C_S504D.SRC_SHIP_LOC_NAME IS 'EDI出荷場所名称';
COMMENT ON COLUMN C_S504D.EDI_ITEM IS 'EDI表示用品番';
COMMENT ON COLUMN C_S504D.EDI_UNIF_NUM IS 'EDI背番号';
COMMENT ON COLUMN C_S504D.ACM_QTY IS 'EDI収容数';
COMMENT ON COLUMN C_S504D.ITEM_NAME IS 'EDI品名';
COMMENT ON COLUMN C_S504D.SUPPLY_PROCESS IS 'EDI供給工程';
COMMENT ON COLUMN C_S504D.SLIP_DIV IS 'EDI帳票区分';
COMMENT ON COLUMN C_S504D.APPL_DIV IS 'EDI適用業務区分';
COMMENT ON COLUMN C_S504D.REGULAR_DIV IS 'EDI定期不定期区分';
COMMENT ON COLUMN C_S504D.REGULAR_DIV_NAME IS 'EDI定期不定期区分名';
COMMENT ON COLUMN C_S504D.EDI_DELV_DATE IS 'EDI納入日';
COMMENT ON COLUMN C_S504D.EDI_DELV_TIME IS 'EDI納入指示時刻';
COMMENT ON COLUMN C_S504D.EDI_DELV_NUM IS 'EDI納入便';
COMMENT ON COLUMN C_S504D.TRAN_ID IS 'EDI輸送識別';
COMMENT ON COLUMN C_S504D.DELV_REQ_NO IS 'EDI納入指示明細';
COMMENT ON COLUMN C_S504D.FRACTION_COMMENT IS 'EDI端数コメント';
COMMENT ON COLUMN C_S504D.KAN_BNO IS 'EDIかん枝番';
COMMENT ON COLUMN C_S504D.CUT_DIV IS 'EDI打切区分';
COMMENT ON COLUMN C_S504D.CUT_DIV_COMMENT IS 'EDI打切コメント';
COMMENT ON COLUMN C_S504D.EDI_AFTER_AREA4 IS 'EDI後工程エリア４';
COMMENT ON COLUMN C_S504D.ITEM_SEQ IS 'EDI品番単位連番';
COMMENT ON COLUMN C_S504D.ITEM_TOTAL_QTY IS 'EDI品番単位総枚数';
COMMENT ON COLUMN C_S504D.DELV_SEQ IS 'EDI納番単位連番';
COMMENT ON COLUMN C_S504D.DELV_TOTAL_QTY IS 'EDI納番単位総枚数';
COMMENT ON COLUMN C_S504D.AFTER_PROCESS_11 IS '後工程エリア１－１';
COMMENT ON COLUMN C_S504D.AFTER_PROCESS_21 IS '後工程エリア２－１';
COMMENT ON COLUMN C_S504D.AFTER_PROCESS_22 IS '後工程エリア２－２';
COMMENT ON COLUMN C_S504D.AFTER_PROCESS_23 IS '後工程エリア２－３';
COMMENT ON COLUMN C_S504D.AFTER_PROCESS_31 IS '後工程エリア３－１';
COMMENT ON COLUMN C_S504D.AFTER_PROCESS_32 IS '後工程エリア３－２';
COMMENT ON COLUMN C_S504D.AFTER_PROCESS_33 IS '後工程エリア３－３';
COMMENT ON COLUMN C_S504D.AFTER_PROCESS_34 IS '後工程エリア３－４';
COMMENT ON COLUMN C_S504D.AFTER_PROCESS_35 IS '後工程エリア３－５';
COMMENT ON COLUMN C_S504D.AFTER_PROCESS_36 IS '後工程エリア３－６';
COMMENT ON COLUMN C_S504D.FREE_SPACE IS 'あき';
COMMENT ON COLUMN C_S504D.RESULT_CD IS '処理結果コード';
COMMENT ON COLUMN C_S504D.MESSAGE_CD IS 'メッセージコード';
COMMENT ON COLUMN C_S504D.USER_ALPHA1 IS 'ユーザ英字１';
COMMENT ON COLUMN C_S504D.USER_ALPHA2 IS 'ユーザ英字２';
COMMENT ON COLUMN C_S504D.USER_ALPHA3 IS 'ユーザ英字３';
COMMENT ON COLUMN C_S504D.USER_NUM1 IS 'ユーザ数字１';
COMMENT ON COLUMN C_S504D.USER_NUM2 IS 'ユーザ数字２';
COMMENT ON COLUMN C_S504D.USER_NUM3 IS 'ユーザ数字３';
COMMENT ON COLUMN C_S504D.USER_DATE IS 'ユーザ日付';
COMMENT ON COLUMN C_S504D.USER_TIME IS 'ユーザ時間';
COMMENT ON COLUMN C_S504D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S504D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S504D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S504D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S504D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S504D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S504D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S504D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S504D
    ADD CONSTRAINT PK_C_S504D PRIMARY KEY (CCN,JOB_NO,FILE_NAME,RECORD_SEQ)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

