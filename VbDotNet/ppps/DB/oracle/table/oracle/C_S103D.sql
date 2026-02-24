------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：手配仕入先マスタ
-- 　　英名（実名）：C_S103D
--                                   2018/04/12(Thu) 18:02:55
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S103D_BACK AS SELECT * FROM C_S103D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S103D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S103D (
    CCN                             VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 会社コード
    VENDOR                          VARCHAR2(5) DEFAULT ' '  NOT NULL ,     -- 仕入先コード
    VEN_LOC                         VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 仕入先LOC
    FACTORY_DIV                     VARCHAR2(1) DEFAULT ' '  NOT NULL ,     -- 仕入先工区
    RECV                            VARCHAR2(2) DEFAULT ' '  NOT NULL ,     -- 受入
    SHIP_LOC                        VARCHAR2(3) DEFAULT ' '  NOT NULL ,     -- 出荷場
    EFFBEG_DATE                     DATE  NOT NULL ,                        -- 適用開始日
    EFFEND_DATE                     DATE ,                                  -- 適用終了日
    MAS_LOC                         VARCHAR2(3) DEFAULT ' ' ,               -- マスタロケーション
    TMC_RECV                        VARCHAR2(2) DEFAULT ' ' ,               -- TMC受入
    DELV_NAME                       VARCHAR2(15) DEFAULT ' ' ,              -- 納入便名
    PRINTER_NUM                     VARCHAR2(2) DEFAULT ' ' ,               -- 帳票出力先
    LAYOUT_ID                       VARCHAR2(2) DEFAULT ' ' ,               -- レイアウトID
    POST_NUM                        VARCHAR2(6) DEFAULT ' ' ,               -- ポストNo
    TOPICS_USER_NO                  NUMBER(3,0) DEFAULT 0 ,                 -- 手配ユーザNo
    KANBAN_ISSUE_FLG                NUMBER(1,0) DEFAULT 0 ,                 -- かんばん発行フラグ
    KAN_DET_ISSUE_FLG               NUMBER(1,0) DEFAULT 0 ,                 -- かん明細発行フラグ
    NO_KAN_DET_ISSUE_FLG            NUMBER(1,0) DEFAULT 0 ,                 -- 0件明細発行フラグ
    PART_ISSUE_FLG                  NUMBER(1,0) DEFAULT 0 ,                 -- 仕切発行フラグ
    RECEIPT_DET_ISSUE_FLG           NUMBER(1,0) DEFAULT 0 ,                 -- 受領明細発行フラグ
    ORDER_ISSUE_FLG                 NUMBER(1,0) DEFAULT 0 ,                 -- 発注実績作成フラグ
    RECV_ISSUE_FLG                  NUMBER(1,0) DEFAULT 0 ,                 -- 受入実績作成フラグ
    RECEIPT_FLG                     NUMBER(1,0) DEFAULT 0 ,                 -- 荷受実績作成フラグ
    ORDER_FILE_FLG                  NUMBER(1,0) DEFAULT 0 ,                 -- 発注ファイル作成フラグ
    INVOICE_FLG                     NUMBER(1,0) DEFAULT 0 ,                 -- 納品書発行フラグ
    KAN_DET_ISSUE_BAK_FLG           NUMBER(1,0) DEFAULT 0 ,                 -- かん明細控発行フラグ
    BOX_TYPE_LIST_FLG               NUMBER(1,0) DEFAULT 0 ,                 -- 箱種一覧発行フラグ
    PRINT_DATA_LINK_FLG             NUMBER(1,0) DEFAULT 0 ,                 -- 帳票発行データ連携フラグ
    SUPPLIED_INV_AFT_TYPE           VARCHAR2(1) DEFAULT ' ' ,               -- 自給納品書種別（後）
    TMC_INVOICE_AFT_TYPE            VARCHAR2(1) DEFAULT ' ' ,               -- TMC納品書種別（後）
    SUPPLIED_INV_BEF_TYPE           VARCHAR2(1) DEFAULT ' ' ,               -- 自給納品書種別（前）
    TMC_INVOICE_BEF_TYPE            VARCHAR2(1) DEFAULT ' ' ,               -- TMC納品書種別（前）
    SUPPLIED_EDI_TYPE               VARCHAR2(1) DEFAULT ' ' ,               -- 自給EDI連携区分
    TMC_EDI_TYPE                    VARCHAR2(1) DEFAULT ' ' ,               -- TMCEDI連携区分
    SUPPLIED_EDI_START_DATE         DATE ,                                  -- 自給EDI連携開始日
    TMC_EDI_START_DATE              DATE ,                                  -- TMCEDI連携開始日
    CYCLE_DAY                       NUMBER(1,0) DEFAULT 0 ,                 -- サイクル(納入日間隔)
    CYCLE_FREQ                      NUMBER(2,0) DEFAULT 0 ,                 -- サイクル(便数)
    CYCLE_AFT                       NUMBER(3,0) DEFAULT 0 ,                 -- サイクル(遅れ便数)
    INITIAL_DATE                    DATE ,                                  -- 初回間隔発注日
    MAIL_DATA_REQUEST_FLG           VARCHAR2(1) DEFAULT ' ' ,               -- メールデータ送信フラグ
    MAIL_PDF_REQUEST_FLG            NUMBER(1,0) DEFAULT 0 ,                 -- メールPDF送信フラグ
    MAIL_ORDER_ISSUE_FLG            NUMBER(1,0) DEFAULT 0 ,                 -- メール発注実績フラグ
    MAIL_RECV_ISSUE_FLG             NUMBER(1,0) DEFAULT 0 ,                 -- メール受入実績フラグ
    MAIL_RECEIPT_FLG                NUMBER(1,0) DEFAULT 0 ,                 -- メール荷受実績フラグ
    MAIL_REQUEST_TIMING             VARCHAR2(1) DEFAULT ' ' ,               -- メール送信タイミング
    MENT_DIV                        NUMBER(1,0) DEFAULT 0 ,                 -- メンテナンス区分
    LINK_DATE                       DATE ,                                  -- TOPICS連携日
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
    STORAGE ( INITIAL 965K NEXT 97K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S103D IS '手配仕入先マスタ';

COMMENT ON COLUMN C_S103D.CCN IS '会社コード';
COMMENT ON COLUMN C_S103D.VENDOR IS '仕入先コード';
COMMENT ON COLUMN C_S103D.VEN_LOC IS '仕入先LOC';
COMMENT ON COLUMN C_S103D.FACTORY_DIV IS '仕入先工区';
COMMENT ON COLUMN C_S103D.RECV IS '受入';
COMMENT ON COLUMN C_S103D.SHIP_LOC IS '出荷場';
COMMENT ON COLUMN C_S103D.EFFBEG_DATE IS '適用開始日';
COMMENT ON COLUMN C_S103D.EFFEND_DATE IS '適用終了日';
COMMENT ON COLUMN C_S103D.MAS_LOC IS 'マスタロケーション';
COMMENT ON COLUMN C_S103D.TMC_RECV IS 'TMC受入';
COMMENT ON COLUMN C_S103D.DELV_NAME IS '納入便名';
COMMENT ON COLUMN C_S103D.PRINTER_NUM IS '帳票出力先';
COMMENT ON COLUMN C_S103D.LAYOUT_ID IS 'レイアウトID';
COMMENT ON COLUMN C_S103D.POST_NUM IS 'ポストNo';
COMMENT ON COLUMN C_S103D.TOPICS_USER_NO IS '手配ユーザNo';
COMMENT ON COLUMN C_S103D.KANBAN_ISSUE_FLG IS 'かんばん発行フラグ';
COMMENT ON COLUMN C_S103D.KAN_DET_ISSUE_FLG IS 'かん明細発行フラグ';
COMMENT ON COLUMN C_S103D.NO_KAN_DET_ISSUE_FLG IS '0件明細発行フラグ';
COMMENT ON COLUMN C_S103D.PART_ISSUE_FLG IS '仕切発行フラグ';
COMMENT ON COLUMN C_S103D.RECEIPT_DET_ISSUE_FLG IS '受領明細発行フラグ';
COMMENT ON COLUMN C_S103D.ORDER_ISSUE_FLG IS '発注実績作成フラグ';
COMMENT ON COLUMN C_S103D.RECV_ISSUE_FLG IS '受入実績作成フラグ';
COMMENT ON COLUMN C_S103D.RECEIPT_FLG IS '荷受実績作成フラグ';
COMMENT ON COLUMN C_S103D.ORDER_FILE_FLG IS '発注ファイル作成フラグ';
COMMENT ON COLUMN C_S103D.INVOICE_FLG IS '納品書発行フラグ';
COMMENT ON COLUMN C_S103D.KAN_DET_ISSUE_BAK_FLG IS 'かん明細控発行フラグ';
COMMENT ON COLUMN C_S103D.BOX_TYPE_LIST_FLG IS '箱種一覧発行フラグ';
COMMENT ON COLUMN C_S103D.PRINT_DATA_LINK_FLG IS '帳票発行データ連携フラグ';
COMMENT ON COLUMN C_S103D.SUPPLIED_INV_AFT_TYPE IS '自給納品書種別（後）';
COMMENT ON COLUMN C_S103D.TMC_INVOICE_AFT_TYPE IS 'TMC納品書種別（後）';
COMMENT ON COLUMN C_S103D.SUPPLIED_INV_BEF_TYPE IS '自給納品書種別（前）';
COMMENT ON COLUMN C_S103D.TMC_INVOICE_BEF_TYPE IS 'TMC納品書種別（前）';
COMMENT ON COLUMN C_S103D.SUPPLIED_EDI_TYPE IS '自給EDI連携区分';
COMMENT ON COLUMN C_S103D.TMC_EDI_TYPE IS 'TMCEDI連携区分';
COMMENT ON COLUMN C_S103D.SUPPLIED_EDI_START_DATE IS '自給EDI連携開始日';
COMMENT ON COLUMN C_S103D.TMC_EDI_START_DATE IS 'TMCEDI連携開始日';
COMMENT ON COLUMN C_S103D.CYCLE_DAY IS 'サイクル(納入日間隔)';
COMMENT ON COLUMN C_S103D.CYCLE_FREQ IS 'サイクル(便数)';
COMMENT ON COLUMN C_S103D.CYCLE_AFT IS 'サイクル(遅れ便数)';
COMMENT ON COLUMN C_S103D.INITIAL_DATE IS '初回間隔発注日';
COMMENT ON COLUMN C_S103D.MAIL_DATA_REQUEST_FLG IS 'メールデータ送信フラグ';
COMMENT ON COLUMN C_S103D.MAIL_PDF_REQUEST_FLG IS 'メールPDF送信フラグ';
COMMENT ON COLUMN C_S103D.MAIL_ORDER_ISSUE_FLG IS 'メール発注実績フラグ';
COMMENT ON COLUMN C_S103D.MAIL_RECV_ISSUE_FLG IS 'メール受入実績フラグ';
COMMENT ON COLUMN C_S103D.MAIL_RECEIPT_FLG IS 'メール荷受実績フラグ';
COMMENT ON COLUMN C_S103D.MAIL_REQUEST_TIMING IS 'メール送信タイミング';
COMMENT ON COLUMN C_S103D.MENT_DIV IS 'メンテナンス区分';
COMMENT ON COLUMN C_S103D.LINK_DATE IS 'TOPICS連携日';
COMMENT ON COLUMN C_S103D.USER_ALPHA1 IS 'ユーザ英字１';
COMMENT ON COLUMN C_S103D.USER_ALPHA2 IS 'ユーザ英字２';
COMMENT ON COLUMN C_S103D.USER_ALPHA3 IS 'ユーザ英字３';
COMMENT ON COLUMN C_S103D.USER_NUM1 IS 'ユーザ数字１';
COMMENT ON COLUMN C_S103D.USER_NUM2 IS 'ユーザ数字２';
COMMENT ON COLUMN C_S103D.USER_NUM3 IS 'ユーザ数字３';
COMMENT ON COLUMN C_S103D.USER_DATE IS 'ユーザ日付';
COMMENT ON COLUMN C_S103D.USER_TIME IS 'ユーザ時間';
COMMENT ON COLUMN C_S103D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S103D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S103D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S103D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S103D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S103D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S103D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S103D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S103D
    ADD CONSTRAINT PK_C_S103D PRIMARY KEY (CCN,VENDOR,VEN_LOC,FACTORY_DIV,RECV,SHIP_LOC,EFFBEG_DATE)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

