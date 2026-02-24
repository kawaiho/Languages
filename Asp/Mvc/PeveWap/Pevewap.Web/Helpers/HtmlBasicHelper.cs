using Pevewap.Core.Util;
using System;
using System.Text;
using System.Web;
using System.Web.Mvc;
using System.Web.Script.Serialization;

namespace Pevewap.Web.Helpers
{
    public static class HtmlBasicHelper
    {

        #region メソッド

        /// <summary>
        /// ページタイトル出力
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="title">タイトル</param>
        /// <param name="imageCssClass">イメージCSSクラス</param>
        /// <returns></returns>
        public static IHtmlString PageTitle(this HtmlHelper helper, string title, string imageCssClass)
        {
            LogUtil.MethodStart();
            var div = new TagBuilder("div");
            div.MergeAttribute("class", "page-title " + imageCssClass);
            div.SetInnerText(title);
            LogUtil.MethodExit();
            return MvcHtmlString.Create(div.ToString());
        }

        /// <summary>
        /// サーバサイド変数をクライアント（JS)変数に変換
        /// </summary>
        /// <param name="name"></param>
        /// <param name="obj"></param>
        /// <returns></returns>
        public static IHtmlString Import(this HtmlHelper helper, string name, object obj, bool isPrivate = true)
        {
            JavaScriptSerializer jss = new JavaScriptSerializer();
            string js = string.Format("{0}{1} = {2};", (isPrivate ? "var " : ""), name, jss.Serialize(obj));
            return MvcHtmlString.Create(js);
        }

        /// <summary>
        /// ページャ出力
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="controllerName">コントローラ名</param>
        /// <param name="totalCount">総件数</param>
        /// <param name="currentPage">現ページ</param>
        /// <param name="resultsPerPage">1ページの表示件数</param>
        /// <returns></returns>
        public static IHtmlString Pager(this HtmlHelper helper, PageCalculator pcalc)
        {
            StringBuilder paging = new StringBuilder();
            // ページ数を算出する((総件数 - 1) / 1ページの表示件数を切り捨て + 1)
            // 現ページが1でない場合
            if (!pcalc.IsFirstPage())
            {
                // 先頭リンク追加
                paging.Append(GetPagingLink(helper, 1, "先頭", "arrff"));
                // 前へリンク追加
                paging.Append(GetPagingLink(helper, pcalc.CurrPage - 1, "前へ", "arrprv"));
            }
            // ページングの開始番号、終了番号を算出する
            int startPage = Math.Max(1, pcalc.CurrPage - 4);
            int endPage = Math.Min(pcalc.LastPage, pcalc.CurrPage + 5);

            // TODO: 終了番号の算出方法を見直し
            if (startPage == 1 && endPage != pcalc.LastPage)
                for (; endPage < pcalc.LastPage && endPage < 10; endPage++) ;
            else if (startPage != 1 && endPage == pcalc.LastPage)
                for (; startPage > 1 && startPage > pcalc.LastPage - 11; startPage--) ;

            // ページ番号追加
            for (int pageIndex = startPage; pageIndex <= endPage; pageIndex++)
                if (pageIndex == pcalc.CurrPage)
                {
                    // 現ページ
                    var span = new TagBuilder("span");
                    span.MergeAttribute("class", "current");
                    span.SetInnerText(pageIndex.ToString());
                    paging.Append(span.ToString());
                }
                else
                    // ページ番号リンク追加
                    paging.Append(GetPagingLink(helper, pageIndex, pageIndex.ToString()));
            // 現ページが最終ページでない場合
            if (!pcalc.IsLastPage())
            {
                // 次へリンク追加
                paging.Append(GetPagingLink(helper, pcalc.CurrPage + 1, "次へ", "arrnxt"));
                // 最終リンク追加
                paging.Append(GetPagingLink(helper, pcalc.LastPage, "末尾", "arrnn"));
            }
            LogUtil.MethodExit();
            return MvcHtmlString.Create(paging.ToString());
        }

        /// <summary>
        /// ページングリンクを取得する
        /// </summary>
        /// <param name="pageIndex">ページインデックス</param>
        /// <param name="innerText">テキスト</param>
        /// <param name="className">クラス名</param> 
        private static string GetPagingLink(this HtmlHelper helper, int pageIndex, string innerText, string className = "")
        {
            LogUtil.MethodStart();
            var span = new TagBuilder("span");
            if (!string.IsNullOrWhiteSpace(className)) span.MergeAttribute("class", className);
            var a = new TagBuilder("a");
            a.MergeAttribute("data-index", "" + pageIndex);
            a.AddCssClass("wap-bind-pagerbtn");
            a.MergeAttribute("href", "#");
            a.SetInnerText(innerText);
            span.InnerHtml = a.ToString();
            LogUtil.MethodExit();
            return span.ToString();
        }

        #endregion

    }
}