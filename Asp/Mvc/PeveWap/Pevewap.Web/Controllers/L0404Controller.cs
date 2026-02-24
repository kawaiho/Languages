using ClosedXML.Excel;
using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.IO;
using System.Web;
using System.Web.Mvc;
using System.Linq;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 固定資産設定一括アップロードコントローラー
    /// </summary>
    public class L0404Controller : BaseController
    {

        #region 定数

        /// <summary>
        /// エラー情報列名
        /// </summary>
        private const string ERR_COLUMN = "ERR_INFO";

        private const int ASSETS_NO_COLNO = 11;

        private const int REVISION_COLNO = 12;

        #endregion

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="param">引数</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0404Model model, L0404Model.L0404Param param)
        {
            LogUtil.MethodStart();
            try
            {
                // 最初のロード時はnull。それ以外は有り
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query == null)
                    // 最初のロード時
                    Clear(model);
                else
                {
                    // 画面遷移先から戻った時
                    // クエリを戻す
                    model.Query = (L0404Model.L0404Query)query;
                    L0404Transaction st = new L0404Transaction(this.Dao);
                    //前回の検索結果を復元する。
                    if (Session[SystemConst.SESSION_KEY.L0404_RESULT] != null)
                        model.Result = (L0404Model.L0404Result)Session[SystemConst.SESSION_KEY.L0404_RESULT];
                    switch (model.Query.REDIRECT_SCREEN_ID)
                    {
                        case SystemConst.SCREEN_ID.L0403:
                            // 固定資産金額内訳
                            // 再検索しない
                            break;
                        case SystemConst.SCREEN_ID.L0902:
                            // 予算単位検索
                            model.Query.CONTRACT_BUDGET = param.BUDGET_UM ?? model.Query.CONTRACT_BUDGET;
                            break;
                        case SystemConst.SCREEN_ID.L0904:
                            // 稟議決裁検索
                            //前回の検索結果を復元する。
                            if (Session[SystemConst.SESSION_KEY.L0404_RESULT] != null)
                                model.Result = (L0404Model.L0404Result)Session[SystemConst.SESSION_KEY.L0404_RESULT];
                            model.Query.APPROVAL_NO = param.APPROVAL_NO ?? model.Query.APPROVAL_NO;
                            model.Query.APPROVAL_BNO = param.APPROVAL_BNO ?? model.Query.APPROVAL_BNO;
                            break;
                    }
                }
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// クリア
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Clear(L0404Model model)
        {
            LogUtil.MethodStart();
            try
            {
                model.Query = new L0404Model.L0404Query();
                model.Result = new L0404Model.L0404Result();
                Session.Remove(SystemConst.SESSION_KEY.L0404_RESULT);
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 画面遷移します
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Redirect(L0404Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0403:
                        // 固定資産金額内訳
                        L0403Model.L0403Query l0403Q = new L0403Model.L0403Query();
                        l0403Q.ASSETS_NO = model.Query.ASSETS_NO;
                        l0403Q.REVISION = model.Query.REVISION;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0403Q);
                        break;
                    case SystemConst.SCREEN_ID.L0902:
                        //予算単位検索
                        L0902Model.L0902Query l0902Q = new L0902Model.L0902Query();
                        l0902Q.BUDGET_UM = model.Query.CONTRACT_BUDGET;
                        l0902Q.SELECT_KB = SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0902Q);
                        break;
                    case SystemConst.SCREEN_ID.L0904:
                        // 稟議決裁検索
                        L0904Model.L0904Query l0904Q = new L0904Model.L0904Query();
                        l0904Q.APPROVAL_NO = model.Query.APPROVAL_NO;
                        l0904Q.APPROVAL_BNO = model.Query.APPROVAL_BNO;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0904Q);
                        break;
                }
                return redirect;
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// ビュー処理前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            LogUtil.MethodStart();
            try
            {
                if (Request.IsAjaxRequest()) return;
                L0404Model model = new L0404Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0404Model;
                }
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                {
                    // 実行ボタンの活性・非活性
                    if (model.Query.RESULT_COUNT == 0)
                        topMenu.AddBumonButton("Execute", SystemConst.HEADER_BUTTON.EXECUTE, true);
                    // EXCELエラーあり
                    else if (model.Query.IS_EXCEL_ERR)
                    {
                        model.Query.UPLOAD_FILE = string.Empty;
                        topMenu.AddBumonButton("Execute", SystemConst.HEADER_BUTTON.EXECUTE, true);
                    }
                    else
                        topMenu.AddBumonButton("Execute", SystemConst.HEADER_BUTTON.EXECUTE);
                    // エラー出力ボタンの活性・非活性
                    topMenu.AddBumonButton("OutputError", SystemConst.HEADER_BUTTON.OUT_ERR, !model.Query.IS_EXCEL_ERR);
                }
                // 監査ログ
                if (filterContext.ActionDescriptor.ActionName == "Execute")
                {
                    string[] upDownVal = filterContext.HttpContext.Request.Params.GetValues("Query.UPDOWN_VALUE");
                    if (upDownVal[0] == "D") base.AuditLogFileDownload(filterContext);
                }
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
            }
            finally
            {
                base.OnActionExecuted(filterContext);
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 表示ボタンクリック（EXCELアップロード）
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult ShowExcelData(HttpPostedFileBase file, L0404Model model)
        {
            const int MAX_FILE_SIZE = 1024 * 1024;
            // ファイルサイズのチェック
            if (MAX_FILE_SIZE < file.ContentLength)
            {
                SetError("Query.REMARKS", SystemConst.MESSAGE_ID.W1138);
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                model.Query.UPLOAD_FILE = null;
                return View("Index", model); ;
            }
            string fileName = string.Empty;
            fileName = Path.GetFileName(file.FileName);
            System.IO.Stream fileContent = file.InputStream;
            DataTable excelDt = null;
            XLWorkbook workbook = new XLWorkbook(fileContent);
            if (workbook.Worksheets.Count > 0)
            {
                excelDt = worksheetToDataTable(workbook.Worksheet(1), model.Result.GetColumnList());
                int fileSize = file.ContentLength;
                // ファイルチェック
                if (CheckForShow(model, excelDt))
                {
                    // トランザクション
                    L0404Transaction st = new L0404Transaction(this.Dao);
                    st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0404);
                    st.Search(model, true, excelDt);
                    model.Query.RESULT_COUNT = model.Result.Table.Rows.Count;
                }
            }
            //アップロードファイル名をクリア
            model.Query.UPLOAD_FILE = null;
            //バックアップ
            Session.GetHistory().BackUp(model.ScreenId, model.Query);
            Session[SystemConst.SESSION_KEY.L0404_RESULT] = model.Result;
            return View("Index", model);
        }

        /// <summary>
        /// EXCELワークシートをデータテーブルに変換
        /// </summary>
        /// <param name="ws"></param>
        /// <param name="cols"></param>
        /// <returns></returns>
        private DataTable worksheetToDataTable(IXLWorksheet ws, List<ResultColumn> cols)
        {
            DataTable dt = new DataTable();
            int lastRow = ws.LastRowUsed().RowNumber();
            int colNo = 1;
            for (int i = 0; i < cols.Count; i++)
                if (cols[i].Visible || cols[i].Name == "ASSETS_NO_LINK")
                {
                    DataColumn dc = new DataColumn();
                    dc.ColumnName = cols[i].Name;
                    dc.Caption = StringUtil.ToStr(ws.Cell(1, colNo).Value);
                    dt.Columns.Add(dc);
                    colNo += 1;
                }
            colNo = 1;
            string assetsNoLink = string.Empty;
            for (int r = 2; r <= lastRow; r++)
            {
                colNo = 1;
                DataRow dr = dt.NewRow();
                dt.NewRow();
                assetsNoLink = StringUtil.ToStr(ws.Cell(r, ASSETS_NO_COLNO).Value) + StringUtil.ToStr(ws.Cell(r, REVISION_COLNO).Value);
                for (int i = 0; i < cols.Count; i++)
                {
                    if (cols[i].Visible)
                    {
                        dr[colNo - 1] = ws.Cell(r, colNo).Value;
                        colNo += 1;
                    }
                    if (cols[i].Name == "ASSETS_NO_LINK")
                    {
                        dr[colNo - 1] = assetsNoLink;
                        colNo += 1;
                    }
                }
                dt.Rows.Add(dr);
            }
            return dt;
        }

        /// <summary>
        /// 実行
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Execute(L0404Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0404Transaction st = new L0404Transaction(this.Dao);
                if (model.Query.UPDOWN_VALUE == "U")
                {
                    // 前回の検索結果を復元する。
                    if (Session[SystemConst.SESSION_KEY.L0404_RESULT] != null)
                        model.Result = (L0404Model.L0404Result)Session[SystemConst.SESSION_KEY.L0404_RESULT];
                    // 入力チェック
                    if (CheckForUpload(model))
                    {
                        // エラーなし
                        model.Query.IS_EXCEL_ERR = false;
                        // 登録処理
                        RegistUpload(model);
                        if (errorModels.MsgInfo.Count == 0)
                        {
                            // 正常終了
                            MessageModel msg = null;
                            msg = st.GetMessage(SystemConst.MESSAGE_ID.I0007, model.Result.UpdateCount.ToString());
                            ViewData.SetOnLoadMessage(msg);
                        }
                    }
                    else
                    {
                        // エラーあり
                        model.Query.IS_EXCEL_ERR = true;
                        //バックアップ
                        Session.GetHistory().BackUp(model.ScreenId, model.Query);
                        Session[SystemConst.SESSION_KEY.L0404_RESULT] = model.Result;
                        MessageModel msg = null;
                        msg = st.GetMessage(SystemConst.MESSAGE_ID.W1127);
                        ViewData.SetOnLoadMessage(msg);
                    }
                }
                else if (model.Query.UPDOWN_VALUE == "D")
                {
                    // ファイルを読み込むバイト型配列を作成する
                    byte[] bs = DownloadForOrg(model);
                    return File(bs, "application/excel", string.Format("{0}_{1}_{2}.xlsx", Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0404).Title, Session.GetUser().UserCode, DateTime.Now.ToString()));
                }
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// EXCELデータの表示前の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="dt">EXCELデータテーブル</param>
        /// <returns>入力エラー無しならTRUE</returns>
        private bool CheckForShow(L0404Model model, DataTable dt)
        {
            LogUtil.MethodStart();
            string msg = "EXCELの内容を確認してください。";
            while (true)
            {
                if (dt == null || dt.Rows.Count <= 0)
                    SetError("Query.REMARKS", SystemConst.MESSAGE_ID.W1140, "表示する", msg);
                else
                {
                    // グリッドの表示カラムのみ出力する
                    var columns = new List<ResultColumn>();
                    int colNo = 0;
                    foreach (var clm in model.Result.GetColumnList().Where(c => c.Visible))
                    {
                        if (clm.Title != dt.Columns[colNo].Caption)
                        {
                            SetError("Query.REMARKS", SystemConst.MESSAGE_ID.W1142, (colNo + 1).ToString(), clm.Title, msg);
                            break;
                        }
                        colNo += 1;
                    }
                }
                break;
            }
            // 入力エラーがある場合
            if (errorModels.MsgInfo.Count > 0)
            {
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                model.Result = new L0404Model.L0404Result();
                return false;
            }
            else
                return true;
        }

        /// <summary>
        /// 登録時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>入力エラー無しならTRUE</returns>
        private bool CheckForUpload(L0404Model model)
        {
            LogUtil.MethodStart();
            L0406Transaction st = new L0406Transaction(this.Dao);
            // エラー情報列の追加
            DataTable dt = model.Result.Table;
            if (dt.Columns.IndexOf(ERR_COLUMN) == -1)
            {
                DataColumn dc = new DataColumn();
                dc.ColumnName = ERR_COLUMN;
                dc.Caption = "エラー情報";
                dt.Columns.Add(dc);
            }
            MessageModel msg = null;
            string.Format(Session.GetMessageMap()[SystemConst.MESSAGE_ID.Q0075].GetDisplayMessage());
            string msgW1123 = Session.GetMessageMap()[SystemConst.MESSAGE_ID.W1123].GetDisplayMessage(); // 「{0}」は必須項目です。
            string msgW1103 = Session.GetMessageMap()[SystemConst.MESSAGE_ID.W1103].GetDisplayMessage(); // 「{0}」が存在しません。
            string msgW1102 = Session.GetMessageMap()[SystemConst.MESSAGE_ID.W1102].GetDisplayMessage(); // 「{0}」は「1」バイト以内で入力してください。
            string msgW1125 = Session.GetMessageMap()[SystemConst.MESSAGE_ID.W1125].GetDisplayMessage(); // 「{0}」は数値のみで入力してください。
            string msgW1116 = Session.GetMessageMap()[SystemConst.MESSAGE_ID.W1116].GetDisplayMessage(); // 「部門修正中」でない固定資産は選択できません。
            string msgW1117 = Session.GetMessageMap()[SystemConst.MESSAGE_ID.W1117].GetDisplayMessage(); // 会計連携済みの固定資産は{0}できません。
            string msgW1136 = Session.GetMessageMap()[SystemConst.MESSAGE_ID.W1136].GetDisplayMessage(); // {0}が重複しています。
            string valOrderNum = string.Empty;
            string valAssetsNo = string.Empty;
            string valRevision = string.Empty;
            string valDividedAmt = string.Empty;
            decimal decDividedAmt = 0;
            string valRemarks = string.Empty;
            // 各行のメッセージ
            string[] rowMsg = new string[dt.Rows.Count];
            string val = string.Empty;
            Dictionary<string, string> dupKeys = new Dictionary<string, string>();
            DataRow dr = null;
            msg = st.GetMessage(SystemConst.MESSAGE_ID.W1123, "伝票番号");
            for (int i = 0; i < dt.Rows.Count; i++)
            {
                dr = dt.Rows[i];
                valOrderNum = StringUtil.ToStr(dr["ORDER_NUM"]);
                valAssetsNo = StringUtil.ToStr(dr["ASSETS_NO"]);
                valRevision = StringUtil.ToStr(dr["REVISION"]);
                valDividedAmt = StringUtil.ToStr(dr["DIVIDED_AMT"]).Replace(",", string.Empty);
                decDividedAmt = 0;  //初期化
                valRemarks = StringUtil.ToStr(dr["REMARKS"]);
                // １．必須チェック
                // １．１．伝票番号
                if (string.IsNullOrWhiteSpace(valOrderNum))
                    rowMsg[i] = joinMessage(string.Format(msgW1123, "伝票番号"), rowMsg[i]);
                // １．２．固定資産番号
                if (string.IsNullOrWhiteSpace(valAssetsNo))
                    rowMsg[i] = joinMessage(string.Format(msgW1123, "固定資産番号"), rowMsg[i]);
                // １．３．版数
                if (string.IsNullOrWhiteSpace(valRevision))
                    rowMsg[i] = joinMessage(string.Format(msgW1123, "版数"), rowMsg[i]);
                // １．４．振分金額
                if (string.IsNullOrWhiteSpace(valDividedAmt))
                    rowMsg[i] = joinMessage(string.Format(msgW1123, "振分金額"), rowMsg[i]);
                // ２．数値チェック
                // ２．１．振分金額
                if (!string.IsNullOrWhiteSpace(valDividedAmt) && !decimal.TryParse(valDividedAmt, out decDividedAmt))
                    rowMsg[i] = joinMessage(string.Format(msgW1125, "振分金額"), rowMsg[i]);
                // ３．バイト数チェック
                // ３．１．伝票番号
                if (ValidateUtil.LenB(valOrderNum) > 20)
                    rowMsg[i] = joinMessage(string.Format(msgW1102, "伝票番号", "20"), rowMsg[i]);
                // ３．２．固定資産番号
                if (ValidateUtil.LenB(valAssetsNo) > 6)
                    rowMsg[i] = joinMessage(string.Format(msgW1102, "固定資産番号", "6"), rowMsg[i]);
                // ３．３．版数
                if (ValidateUtil.LenB(valRevision) > 2)
                    rowMsg[i] = joinMessage(string.Format(msgW1102, "版数", "2"), rowMsg[i]);
                // ３．４．振分金額
                if (ValidateUtil.LenB(decDividedAmt.ToString().Replace("-", string.Empty)) > 12)
                    rowMsg[i] = joinMessage(string.Format(msgW1102, "振分金額", "12"), rowMsg[i]);
                // ３．５．振分備考
                if (ValidateUtil.LenB(valRemarks) > 50)
                    rowMsg[i] = joinMessage(string.Format(msgW1102, "振分備考", "50"), rowMsg[i]);
                // ４．存在チェック
                // ４．１．伝票番号
                if (!string.IsNullOrWhiteSpace(valOrderNum) && !st.ExistsOrderNum(getOrderNum(valOrderNum)))
                    rowMsg[i] = joinMessage(string.Format(msgW1103, "伝票番号"), rowMsg[i]);
                // ５．固定資産のチェック
                if (!string.IsNullOrWhiteSpace(valAssetsNo) && !string.IsNullOrWhiteSpace(valRevision))
                {
                    DataTable checkDt = st.GetAssetsInfo(SystemConst.CCN_DEFAULT, valAssetsNo, valRevision);
                    if (checkDt == null || checkDt.Rows.Count == 0)
                        // ４．２．固定資産番号
                        rowMsg[i] = joinMessage(string.Format(msgW1103, "固定資産番号"), rowMsg[i]);
                    else
                    {
                        // ５．１．ステータス
                        string status = StringUtil.ToStr(checkDt.Rows[0]["STATUS"]);
                        if (!SystemConst.STATUS.MODYFING.Equals(status))
                            //ステータスが「01:部門修正中」以外の場合はエラー
                            rowMsg[i] = joinMessage(string.Format(msgW1116, string.Empty), rowMsg[i]);
                    }
                }
                // ６．重複行チェック
                if (!string.IsNullOrWhiteSpace(valOrderNum) && !string.IsNullOrWhiteSpace(valAssetsNo) && !string.IsNullOrWhiteSpace(valRevision))
                {
                    //伝票番号、固定資産番号、版数が入力されている場合のみ重複チェックを行う。
                    string key = valOrderNum + valAssetsNo + valRevision;
                    if (dupKeys.ContainsKey(key))
                        rowMsg[i] = joinMessage(string.Format(msgW1136, "同じ伝票番号で固定資産番号、版数"), rowMsg[i]);
                    else
                        dupKeys.Add(key, key);
                }
            }
            // エラー有無
            bool isErr = false;
            for (int i = 0; i < rowMsg.Length; i++)
                if (!string.IsNullOrWhiteSpace(StringUtil.ToStr(rowMsg[i])))
                {
                    // 入力エラーがある場合
                    isErr = true;
                    break;
                }
            if (isErr)
                for (int i = 0; i < rowMsg.Length; i++)
                    dt.Rows[i][ERR_COLUMN] = rowMsg[i];
            return !isErr;
        }

        /// <summary>
        /// エラー内容に出力するメッセージを結合する。
        /// </summary>
        /// <param name="msg"></param>
        /// <param name="msgList"></param>
        /// <returns></returns>
        private string joinMessage(string msg, string msgList)
        {
            string ans = msgList;
            if (string.IsNullOrWhiteSpace(ans))
                ans = msg;
            else
                ans = ans + ";" + msg;
            return ans;
        }

        /// <summary>
        /// アップロードデータ登録
        /// </summary>
        /// <param name="model"></param>
        private void RegistUpload(L0404Model model)
        {
            //トランザクション開始
            var tran = Dao.BeginTrans();
            L0401Transaction stL0401 = new L0401Transaction(Dao);
            try
            {
                //セッションからユーザコードを取得
                string userId = Session.GetUser().UserUid;
                //データ加工用のデータビューを作成
                DataView dv = new DataView(model.Result.Table);
                //伝票番号、固定資産番号、版数で並び替え
                dv.Sort = "ORDER_NUM, ASSETS_NO, REVISION";
                //(a).伝票番号が重複しないデータテーブルを取得
                DataTable dtOrderNum = dv.ToTable(true, new string[] { "ORDER_NUM" });
                //EXCELデータを取得
                DataTable dtExcel = dv.ToTable();
                //伝票番号データテーブルに一致する発注振分情報を取得
                DataTable dtAssetsNo = null;
                DataTable dtWork = null;
                foreach (DataRow orderNumRow in dtOrderNum.Rows)
                {
                    L0401Model.L0401Query query = new L0401Model.L0401Query();
                    query.ORDER_NUM = StringUtil.ToDbStrVal(orderNumRow["ORDER_NUM"]);
                    DataTable dt = stL0401.SelectList(query);
                    if (dt != null)
                    {
                        if (dtWork == null)
                            dtWork = dt.Clone();
                        foreach (DataRow assetsNoRow in dt.Rows)
                            dtWork.ImportRow(assetsNoRow);
                    }
                }
                if (dtWork != null && 0 < dtWork.Rows.Count)
                {
                    DataView dvAssetsNo = new DataView(dtWork);
                    //固定資産番号、版数で並び替え
                    dvAssetsNo.Sort = "ASSETS_NO, REVISION";
                    //(b).固定資産番号、版数が重複しないデータテーブルを取得
                    dtAssetsNo = dvAssetsNo.ToTable(true, new string[] { "ASSETS_NO", "REVISION" });
                }
                //EXCELの元データを固定資産番号、版数で並び替え
                dv.Sort = "ASSETS_NO, REVISION";
                if (dtAssetsNo == null)
                    //DBに登録済みの発注振分情報が存在しない場合はEXCELのデータでデータテーブルを作成する。
                    dtAssetsNo = dv.ToTable(true, new string[] { "ASSETS_NO", "REVISION" });
                else
                {
                    //(b).のデータテーブルにEXCELデータの重複しない固定資産番号、版数のデータを追加する。
                    foreach (DataRowView drv in dv)
                    {
                        string filter = string.Format("ASSETS_NO = '{0}' AND REVISION = '{1}'", StringUtil.ToDbStrVal(drv.Row["ASSETS_NO"]), StringUtil.ToDbStrVal(drv.Row["REVISION"]));
                        DataRow[] drs = dtAssetsNo.Select(filter);
                        if (drs == null || drs.Length == 0)
                        {
                            DataRow newRow = dtAssetsNo.NewRow();
                            newRow["ASSETS_NO"] = StringUtil.ToDbStrVal(drv.Row["ASSETS_NO"]);
                            newRow["REVISION"] = StringUtil.ToDbStrVal(drv.Row["REVISION"]);
                            dtAssetsNo.Rows.Add(newRow);
                        }
                    }
                    dtAssetsNo.AcceptChanges();
                }
                //(c).固定資産番号データテーブルを固定資産番号、版数で並び替え
                DataTable dtMarged = null;
                if (dtAssetsNo != null && 0 < dtAssetsNo.Rows.Count)
                {
                    dtMarged = dtAssetsNo.Clone();
                    DataView dvAssetsNo = new DataView(dtAssetsNo);
                    dvAssetsNo.Sort = "ASSETS_NO, REVISION";
                    dtMarged = dvAssetsNo.ToTable(true, new string[] { "ASSETS_NO", "REVISION" });
                }
                if (dtOrderNum != null && 0 < dtOrderNum.Rows.Count)
                    foreach (DataRow row in dtOrderNum.Rows)
                    {
                        //(a)の伝票番号に一致する発注振分情報を削除
                        string orderNum = StringUtil.ToDbStrVal(row["ORDER_NUM"]);
                        stL0401.DeleteDividedOrderInfo(SystemConst.CCN_DEFAULT, orderNum);
                        //EXCELデータの対象伝票番号の発注振分情報を追加
                        string filter = string.Format("ORDER_NUM = '{0}'", orderNum);
                        stL0401.InsertDividedOrderInfo(dtExcel.Select(filter), orderNum, userId, model.ScreenId);
                    }
                if (dtMarged != null && 0 < dtMarged.Rows.Count)
                    foreach (DataRow row in dtMarged.Rows)
                    {
                        //(c)の固定資産番号、版数の金額を更新
                        int updateCount = stL0401.UpdateAssetsInfo(row, model.ScreenId, userId);
                        if (updateCount == 0)
                        {
                            //更新失敗時はロールバックして処理終了
                            tran.Rollback();
                            string errAssetsNo = StringUtil.ToFormVal(row["ASSETS_NO"]);
                            string errRevision = StringUtil.ToFormVal(row["REVISION"]);
                            SetError("GridEdit", SystemConst.MESSAGE_ID.W1143, new string[] { errAssetsNo, errRevision });
                            return;
                        }
                    }
                //コミット
                tran.Commit();
            }
            catch (Exception)
            {
                //ロールバック
                if (tran.Connection.State == ConnectionState.Open) tran.Rollback();
                throw;
            }
            finally
            {
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                }
            }
        }

        /// <summary>
        /// 検索
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全てのデータを取得するかどうか</param>
        /// <returns>ActionResult</returns>
        /// <remarks>ページングで呼ばれる為、必要</remarks>
        public ActionResult Search(L0404Model model, bool isAll = false)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0404Transaction st = new L0404Transaction(this.Dao);
                st.Search(model, isAll);
                model.Query.RESULT_COUNT = model.Result.Table.Rows.Count;
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0404_RESULT] = model.Result;
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 件数チェック
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult SearchCheck(L0404Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0404Transaction st = new L0404Transaction(this.Dao);
                st.Search(model);
                int maxCnt = Int32.Parse(ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.SEARCH_LIMIT_COUNT]);
                if (model.Query.TotalCount > maxCnt)
                    return Json(new { result = "over", count = model.Query.TotalCount });
                else
                    return Json(new { result = "success", count = model.Query.TotalCount });
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// エラーEXCELの出力処理
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult OutputError(L0404Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //前回の検索結果を復元する。
                if (Session[SystemConst.SESSION_KEY.L0404_RESULT] != null)
                    model.Result = (L0404Model.L0404Result)Session[SystemConst.SESSION_KEY.L0404_RESULT];
                byte[] bs = ExcelUtil.CreateCustomizedExcel(model.Result, true);
                return File(bs, "application/excel", string.Format("{0}_{1}_{2}.xlsx", Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0404).Title + "（エラー情報含む）", Session.GetUser().UserCode, DateTime.Now.ToString()));
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 出力
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        private byte[] DownloadForOrg(L0404Model model)
        {
            // トランザクション
            L0404Transaction st = new L0404Transaction(this.Dao);
            model.Query = (L0404Model.L0404Query)Session.GetHistory().Recovery(model.ScreenId);
            //全件取得（ページングしない）
            Search(model, true);
            var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0404).Title;
            byte[] bs = ExcelUtil.CreateCustomizedExcel(model.Result, false);
            return bs;
        }

        /// <summary>
        /// 出力（共通機能）
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Download(L0404Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0404Transaction st = new L0404Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0404);
                //全件取得（ページングしない）
                st.Search(model, true);
                model.Query.RESULT_COUNT = model.Result.Table.Rows.Count;
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0404_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0404Model.L0404Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0404Model.L0404Result)Session[SystemConst.SESSION_KEY.L0404_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0404).Title;
                // ファイルを読み込むバイト型配列を作成する
                byte[] bs = ExcelUtil.CreateSimpleReport(model.Result, title);
                return File(bs, "application/excel", string.Format("project_{0}_{1}.xlsx", Session.GetUser().UserCode, DateTime.Now.ToString()));
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 予算単位名称を返します
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <param name="selKb">絞り込み区分</param>
        /// <returns>予算単位名称</returns>
        public ActionResult GetBudgetName(string budget, string selKb)
        {
            L0406Transaction st = new L0406Transaction(this.Dao);
            string bName = string.Empty;
            switch (selKb)
            {
                case SystemConst.BUDGET_SELECT_KB.NO_LIMIT:
                    BatchModel batModel = new BatchModel();
                    if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                        batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
                    bName = st.GetBudgetName(batModel.CurrentYear, budget);
                    break;
                case SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT:
                    bName = st.GetContractBudgetName(budget);
                    break;
            }
            // セッション．バッチ情報を取得
            return Json(new { name = bName });
        }

        /// <summary>
        /// 案件名称を返します
        /// </summary>
        /// <param name="approval_no">稟議決裁番号</param>
        /// <param name="approval_bno">稟議枝番</param>
        /// <returns>案件名称</returns>
        public ActionResult GetSubjectName(string approval_no, string approval_bno)
        {
            L0404Transaction st = new L0404Transaction(this.Dao);
            string subjectName = st.GetSubjectName(approval_no, approval_bno);
            return Json(new { name = subjectName });
        }

        private string getOrderNum(string orderNum)
        {
            if (orderNum.Length == 12)
                return "        " + orderNum;
            else
                return orderNum;
        }

        #endregion

    }
}