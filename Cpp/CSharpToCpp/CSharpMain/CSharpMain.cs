using System;
using System.Text;
using System.Runtime.InteropServices;

namespace CPlusTest
{
    /// <summary>
    /// C++の関数を実行するクラス
    /// </summary>
    /// <remarks>
    /// ・実行方法は以下の２通りあり
    /// 　①C++のdllをロードする　②C++のdllをインポートする
    /// ・②の方が記述はシンプル
    /// ・全角文字のやり取りではUnicode指定が必要になるため、②を採用する
    /// </remarks>
    public class CSharpMain
    {
        #region 定数・変数

        /// <summary>
        /// C++のDLL
        /// </summary>
        private const string CPP_DLL_PATH = @"C:\Croud\OneDrive\Language\Cpp\CSharpToCpp\Debug\CppClassLibrary.dll";

        // 本番では以下を有効にする。実行ファイルと同じフォルダに以下のdllファイルを置く
        //private const string CPP_DLL_PATH = "CppClassLibrary.dll";

        /// <summary>
        /// メソッドの実行結果：成功
        /// </summary>
        private const int RESULT_SUCCESS = 0;
        /// <summary>
        /// メソッドの実行結果：失敗
        /// </summary>
        private const int RESULT_FAILED = -1;

        /// <summary>
        /// C++の関数名
        /// </summary>
        private const string FUNCTION_PLUS = "Plus";
        private const string FUNCTION_COMBINE = "Combine";
        private const string FUNCTION_GET_STRING = "GetString";

        #endregion

        #region 定義情報

        /// <summary>
        /// WIN32API LoadLibrary()関数の定義
        /// </summary>
        /// <param name="lpFileName">ライブラリファイルパス</param>
        /// <returns>ライブラリのハンドル</returns>
        [DllImport("kernel32", CharSet = CharSet.Unicode, SetLastError = true)]
        private static extern IntPtr LoadLibrary(string lpFileName);

        /// <summary>
        /// WIN32API FreeLibrary()関数の定義
        /// </summary>
        /// <param name="hModule">ライブラリのハンドル</param>
        /// <returns>
        /// 実行結果
        ///     true:成功 false:失敗
        /// </returns>
        [DllImport("kernel32", SetLastError = true)]
        private static extern bool FreeLibrary(IntPtr hModule);

        /// <summary>
        /// WIN32API GetProcAddress()関数の定義
        /// </summary>
        /// <param name="hModule">ライブラリのハンドル</param>
        /// <param name="lpProcName">関数名</param>
        /// <returns>関数のアドレス</returns>
        [DllImport("kernel32", CharSet = CharSet.Ansi, SetLastError = true, ExactSpelling = false)]
        private static extern IntPtr GetProcAddress(IntPtr hModule, string lpProcName);

        [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
        private delegate int CallbackDelegate([MarshalAs(UnmanagedType.LPWStr)]string message);

        [DllImport(CPP_DLL_PATH, EntryPoint = "CallBackTest", CharSet = CharSet.Unicode, CallingConvention = CallingConvention.Cdecl)]
        private extern static int ShowMessage(string message, [MarshalAs(UnmanagedType.FunctionPtr)] CallbackDelegate callback);

        /// <summary>
        /// 加算（デリゲート定義）
        /// </summary>
        /// <param name="int1"></param>
        /// <param name="int2"></param>
        /// <returns></returns>
        private delegate int plus(int int1, int int2);

        /// <summary>
        /// 文字列の結合
        /// </summary>
        /// <param name="sb"></param>
        /// <param name="str1"></param>
        /// <param name="str2"></param>
        /// <returns></returns>
        private delegate bool combine(StringBuilder sb, string str1, string str2);

        /// <summary>
        /// 文字列の取得
        /// </summary>
        /// <param name="sb1"></param>
        /// <returns></returns>
        private delegate bool getString(StringBuilder sb1);

        /// <summary>
        /// 戻り値が配列
        /// </summary>
        /// <param name="length"></param>
        /// <returns></returns>
        /// <remarks>関数名はラッパークラスの関数名を指定（大文字・小文字区別する）</remarks>
        [DllImport(CPP_DLL_PATH, CallingConvention = CallingConvention.Cdecl)]
        private extern static IntPtr GetIntPtr(int length);

        /// <summary>
        /// 引数が配列
        /// </summary>
        /// <param name="arr"></param>
        /// <param name="length"></param>
        [DllImport(CPP_DLL_PATH, CallingConvention = CallingConvention.Cdecl)]
        private extern static void SetIntPtr(IntPtr arr, int length);

        /// <summary>
        /// 全角文字列の取得
        /// </summary>
        /// <param name="sb1"></param>
        /// <param name="sb2"></param>
        /// <returns></returns>
        [DllImport(CPP_DLL_PATH, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        // 下記はUnicode指定がないので、文字化けする
        //[DllImport(CPP_DLL_PATH, CallingConvention = CallingConvention.Cdecl)]
        private extern static bool GetWideString(StringBuilder sb1, StringBuilder sb2);

        #endregion

        /// <summary>
        /// 加算の実行
        /// </summary>
        /// <returns>実行結果（0:成功 0以外:失敗）</returns>
        internal static int ExecutePlus(int plus1, int plus2, out int plusRes)
        {
            //[ 実行結果の初期値に
            int ret = RESULT_SUCCESS;
            plusRes = 0;

            //[ finallyブロックで処理を行うためtryブロックの外で変数宣言する。 ]
            IntPtr hLib = IntPtr.Zero;

            try
            {
                hLib = LoadLibrary(CPP_DLL_PATH);

                if(IntPtr.Zero == hLib)
                {
                    return RESULT_FAILED;
                }

                //[ CSPプラスラッパーDLLの関数を利用するため ]
                IntPtr plusAddress = GetProcAddress(hLib, FUNCTION_PLUS);
                if(IntPtr.Zero == plusAddress)
                {
                    return RESULT_FAILED;
                }

                //[ 関数のアドレスをデリゲートに変換する。 ]
                plus plus = (plus)Marshal.GetDelegateForFunctionPointer(plusAddress, typeof(plus));
                plusRes = plus(plus1, plus2);
                Console.WriteLine("ExecutePlus:" + plusRes);

            }
            catch(Exception ex)
            {
                Console.WriteLine("例外エラー発生:" + ex.Message);
                System.Diagnostics.Debug.WriteLine($"{ex.Message}");
                //[ 例外発生時は接続失敗とみなすため実行結果に-1を設定する。 ]
                ret = RESULT_FAILED;

                throw ex;
            }
            finally
            {
                if(IntPtr.Zero != hLib)
                {
                    //[[ ライブラリのマップ開放のためWIN32API FreeLibrary()を呼び出す。 ]]
                    FreeLibrary(hLib);
                }
            }

            return ret;
        }

        /// <summary>
        /// 文字列結合
        /// </summary>
        /// <returns>実行結果（0:成功 0以外:失敗）</returns>
        internal static int ExecuteCombine(string text1, string text2, out string combinedText)
        {
            //[ 実行結果の初期値に
            int ret = RESULT_SUCCESS;
            combinedText = string.Empty;

            //[ finallyブロックで処理を行うためtryブロックの外で変数宣言する。 ]
            IntPtr hLib = IntPtr.Zero;

            try
            {
                hLib = LoadLibrary(CPP_DLL_PATH);

                if(IntPtr.Zero == hLib)
                {
                    return RESULT_FAILED;
                }

                //[ CSPプラスラッパーDLLの関数を利用するため ]
                IntPtr combineAddress = GetProcAddress(hLib, FUNCTION_COMBINE);
                if(IntPtr.Zero == combineAddress)
                {
                    return RESULT_FAILED;
                }

                //[ 関数のアドレスをデリゲートに変換する。 ]
                combine combine = (combine)Marshal.GetDelegateForFunctionPointer(combineAddress, typeof(combine));
                Console.WriteLine("ExecuteCombine");

                // CharSet.Ansi は OS の標準現地固有エンコーディングを UTF-16 に自動変換する指定
                // 日本語 OS の場合 CP932 → UTF-16
                StringBuilder sb = new StringBuilder(256);

                bool res = combine(sb, text1, text2);
                combinedText = sb.ToString();

                Console.WriteLine("ExecuteCombine:" + combinedText);
            }
            catch(Exception ex)
            {
                Console.WriteLine("例外エラー発生:" + ex.Message);
                System.Diagnostics.Debug.WriteLine($"{ex.Message}");
                //[ 例外発生時は接続失敗とみなすため実行結果に-1を設定する。 ]
                ret = RESULT_FAILED;

                throw ex;
            }
            finally
            {
                if(IntPtr.Zero != hLib)
                {
                    //[[ ライブラリのマップ開放のためWIN32API FreeLibrary()を呼び出す。 ]]
                    FreeLibrary(hLib);
                }
            }

            return ret;
        }

        // 戻り値がポインタの場合
        public static int[] ExecuteGetIntPtr()
        {
            const int NUM = 5;
            int[] arr = new int[NUM];

            // 戻り値のポインタをIntPtrで受け取る
            IntPtr ptr = GetIntPtr(NUM);

            // マネージ配列へコピー
            Marshal.Copy(ptr, arr, 0, NUM);

            Console.WriteLine("== arr_a ==");
            foreach(int n in arr)
            {
                Console.Write(n + " ");
            }
            Console.WriteLine("\n");

            return arr;
        }

        // 引数がポインタの場合
        public static int[] ExecuteSetIntPtr()
        {
            const int NUM = 5;
            int[] arr = new int[NUM];

            // アンマネージ配列のメモリを確保
            IntPtr ptr = Marshal.AllocCoTaskMem(Marshal.SizeOf(typeof(int)) * NUM);

            // 引数でポインタを渡す
            SetIntPtr(ptr, NUM);

            // マネージ配列へコピー
            Marshal.Copy(ptr, arr, 0, NUM);

            // アンマネージ配列のメモリを解放
            Marshal.FreeCoTaskMem(ptr);

            Console.WriteLine("== arr_b ==");
            foreach(int n in arr)
            {
                Console.Write(n + " ");
            }
            Console.WriteLine("\n");

            return arr;
        }

        /// <summary>
        /// 文字列取得
        /// </summary>
        /// <param name="text1"></param>
        /// <returns>実行結果（0:成功 0以外:失敗）</returns>
        public static int ExecuteGetString(out string text1)
        {
            //[ 実行結果の初期値に
            text1 = string.Empty;
            int ret = RESULT_SUCCESS;

            //[ finallyブロックで処理を行うためtryブロックの外で変数宣言する。 ]
            IntPtr hLib = IntPtr.Zero;

            try
            {
                hLib = LoadLibrary(CPP_DLL_PATH);

                if(IntPtr.Zero == hLib)
                {
                    return RESULT_FAILED;
                }

                //[ CSPプラスラッパーDLLの関数を利用するため ]
                IntPtr address = GetProcAddress(hLib, FUNCTION_GET_STRING);
                if(IntPtr.Zero == address)
                {
                    return RESULT_FAILED;
                }

                //[ 関数のアドレスをデリゲートに変換する。 ]
                getString getString = (getString)Marshal.GetDelegateForFunctionPointer(address, typeof(getString));
                Console.WriteLine("ExecuteGetString");

                StringBuilder sb1 = new StringBuilder(256);

                bool res = getString(sb1);

                text1 = sb1.ToString();

                Console.WriteLine("text1:" + text1);

            }
            catch(Exception ex)
            {
                Console.WriteLine("例外エラー発生:" + ex.Message);
                System.Diagnostics.Debug.WriteLine($"{ex.Message}");
                //[ 例外発生時は接続失敗とみなすため実行結果に-1を設定する。 ]
                ret = RESULT_FAILED;

                throw ex;
            }
            finally
            {
                if(IntPtr.Zero != hLib)
                {
                    //[[ ライブラリのマップ開放のためWIN32API FreeLibrary()を呼び出す。 ]]
                    FreeLibrary(hLib);
                }
            }

            return ret;
        }

        /// <summary>
        /// 全角文字列の取得
        /// </summary>
        /// <param name="text1"></param>
        /// <param name="text2"></param>
        /// <returns>実行結果（0:成功 0以外:失敗）</returns>
        public static int ExecuteGetWideString(out string text1, out string text2)
        {
            //[ 実行結果の初期値に
            text1 = string.Empty;
            text2 = string.Empty;
            int ret = RESULT_SUCCESS;

            try
            {
                Console.WriteLine("ExecuteGetWideString");

                StringBuilder sb1 = new StringBuilder(256);
                StringBuilder sb2 = new StringBuilder(256);

                bool res = GetWideString(sb1, sb2);

                text1 = sb1.ToString();
                text2 = sb2.ToString();

                Console.WriteLine("text1:" + text1);
                Console.WriteLine("text2:" + text2);
            }
            catch(Exception ex)
            {
                Console.WriteLine("例外エラー発生:" + ex.Message);
                System.Diagnostics.Debug.WriteLine($"{ex.Message}");
                //[ 例外発生時は接続失敗とみなすため実行結果に-1を設定する。 ]
                ret = RESULT_FAILED;

                throw ex;
            }

            return ret;
        }

        public static void CallBackTest()
        {
            CallbackDelegate pn = ProgressNotifier;
            CallBackMain("処理を開始します（C#側で定義した文字列）", pn);
        }

        /// <summary>
        /// DLL関数のラッパー
        /// </summary>
        private static int CallBackMain(string message, CallbackDelegate callback)
        {
            int res = ShowMessage(message, callback);
            return res;
        }

        static int res;
        /// <summary>
        /// DLL側の処理内の各チェックポイントでコールバックされる。
        /// <param name="progressMessage">処理状況を示すメッセージ</param>
        /// </summary>
        private static int ProgressNotifier(string progressMessage)
        {
            Console.WriteLine($"Progress :{progressMessage}.");
            res += 1;
            return res;
        }

    }
}
