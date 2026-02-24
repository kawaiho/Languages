using Pevewap.Core.Const;
using System;
using System.Configuration;
using System.Runtime.InteropServices;
using System.Security.Principal;

namespace Pevewap.Core.Util
{
    /// <summary>
    /// 偽装ユーティリティクラス
    /// </summary>
    public class Impersonate : IDisposable
    {

        #region フィールド

        /// <summary>
        /// 偽装するWindowsアカウント情報
        /// </summary>
        private WindowsIdentity impersonatedIdentity = null;

        /// <summary>
        /// 偽装コンテキスト
        /// </summary>
        private WindowsImpersonationContext context = null;

        #endregion

        #region プロパティ

        /// <summary>
        /// 破棄済みかどうか
        /// </summary>
        public bool IsDisposed { get; private set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="user">ユーザ</param>
        /// <param name="domain">ドメイン</param>
        /// <param name="password">パスワード</param>
        public Impersonate(string user, string domain, string password)
        {
            //偽装準備
            Setup(user, domain, password);
        }

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public Impersonate()
        {
            string user;
            string domain;
            string password;
            GetImpersonateUserInfo(out user, out domain, out password);
            Setup(user, domain, password);
        }

        #endregion

        #region デストラクタ

        /// <summary>
        /// デストラクタ
        /// </summary>
        ~Impersonate()
        {
            Dispose(false);
        }

        /// <summary>
        /// 破棄します
        /// </summary>
        public void Dispose()
        {
            Dispose(true);
            GC.SuppressFinalize(this);
        }

        /// <summary>
        /// 破棄します
        /// </summary>
        /// <param name="disposing">管理リソースを破棄する</param>
        protected virtual void Dispose(bool disposing)
        {
            if (!IsDisposed && disposing)
            {
                if (impersonatedIdentity != null)
                {
                    impersonatedIdentity.Dispose();
                    impersonatedIdentity = null;
                }
                if (context != null)
                {
                    context.Dispose();
                    context = null;
                }
                IsDisposed = true;
            }
        }

        #endregion

        #region メソッド

        /// <summary>
        /// 偽装処理の準備
        /// </summary>
        /// <param name="user"></param>
        /// <param name="domain"></param>
        /// <param name="password"></param>
        public void Setup(string user, string domain, string password)
        {
            System.IntPtr token = System.IntPtr.Zero;
            System.IntPtr tokenDuplicate = System.IntPtr.Zero;
            //WindowsOSの認証, トークンの複製
            if (NativeMethods.RevertToSelf()
                    && NativeMethods.LogonUserA(user, domain, password, NativeMethods.LOGON32_LOGON_INTERACTIVE, NativeMethods.LOGON32_PROVIDER_DEFAULT, out token)
                    && NativeMethods.DuplicateToken(token, 2, out tokenDuplicate))
                //Windowsアカウント情報のインスタンス作成
                impersonatedIdentity = new WindowsIdentity(tokenDuplicate);
            //不要なハンドルを破棄
            if (!tokenDuplicate.Equals(System.IntPtr.Zero))
                NativeMethods.CloseHandle(tokenDuplicate);
            if (!token.Equals(System.IntPtr.Zero))
                NativeMethods.CloseHandle(token);
        }

        /// <summary>
        /// 偽装を実行します。
        /// </summary>
        public void Execute()
        {
            if (impersonatedIdentity == null)
            {
                //Windowsユーザのログインが失敗している場合はExceptionをThrowします。
                //throw new Exception("偽装に失敗しました。");
                LogUtil.Fatal(new Exception("偽装に失敗しました。"));
                return;
            }
            //偽装を実行
            context = impersonatedIdentity.Impersonate();
            if (context != null)
                LogUtil.Debug("偽装成功 [" + impersonatedIdentity.Name + "]");
        }

        /// <summary>
        /// 偽装を解除します。
        /// </summary>
        public void Undo()
        {
            if (context == null)
            {
                //Windowsユーザのログインが失敗している場合はExceptionをThrowします。
                //throw new Exception("偽装の解除に失敗しました。");
                LogUtil.Fatal(new Exception("偽装の解除に失敗しました。"));
                return;
            }
            //偽装の解除を実行
            context.Undo();
            //使用していたコンテキストを解放
            context.Dispose();
            context = null;
            LogUtil.Debug("偽装解除成功");
        }

        /// <summary>
        /// 偽装アカウント情報取得
        /// </summary>
        /// <param name="user"></param>
        /// <param name="domain"></param>
        /// <param name="password"></param>
        private void GetImpersonateUserInfo(out string user, out string domain, out string password)
        {
            user = ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.IMPERSONATE_USER];
            domain = ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.IMPERSONATE_DOMAIN];
            password = ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.IMPERSONATE_PASSWORD];
        }

        #endregion

    }
}