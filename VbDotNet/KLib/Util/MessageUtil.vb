Namespace Util

    ''' <summary>
    ''' メッセージ処理
    ''' </summary>
    ''' <remarks></remarks>
    Public Class MessageUtil

#Region "定型メッセージ"

        'データベース
        Public Class DataBase
            Public Const MSG_SELECTCOUNT_ZERO As String = "対象レコードがゼロ件です。"
            Public Const MSG_UPDATECOUNT_WRONG As String = "更新件数が不正です。"
            Public Const MSG_SELECTCOUNT_WRONG As String = "抽出件数が不正です。"
        End Class

#End Region

        Enum ShowMessaageKb
            例外エラーメッセージのみ
            全てのメッセージ
        End Enum

        ''' <summary>
        ''' 例外エラーメッセージを表示する
        ''' </summary>
        ''' <param name="ex">例外オブジェクト</param>
        ''' <param name="kb">例外エラーメッセージ表示区分</param>
        ''' <remarks></remarks>
        Public Shared Sub ShowExceptionMessaage(ByVal ex As Exception, Optional ByVal kb As ShowMessaageKb = ShowMessaageKb.例外エラーメッセージのみ)

            If ex Is Nothing Then Exit Sub

            Dim msg As String = GetExceptionMessaage(ex, kb)

            '最前面に表示する
            MessageBox.Show(msg, "例外エラー", MessageBoxButtons.OK, MessageBoxIcon.Error, MessageBoxDefaultButton.Button1, MessageBoxOptions.DefaultDesktopOnly)

        End Sub

        ''' <summary>
        ''' 例外エラーメッセージを取得する
        ''' </summary>
        ''' <param name="ex">例外オブジェクト</param>
        ''' <returns>メッセージ</returns>
        Public Shared Function GetExceptionMessaage(ByVal ex As Exception, Optional ByVal kb As ShowMessaageKb = ShowMessaageKb.例外エラーメッセージのみ) As String

            If ex Is Nothing Then
                Return ""
            End If

            Dim tempEx As Exception = Nothing
            Dim listEx As New List(Of Exception)

            tempEx = ex

            While True

                listEx.Add(tempEx)

                If tempEx.InnerException IsNot Nothing Then
                    tempEx = tempEx.InnerException

                Else
                    Exit While

                End If

            End While


            Dim msg As String = String.Empty

            If kb = ShowMessaageKb.例外エラーメッセージのみ Then
                '例外エラーメッセージのみ
                If listEx.Count = 1 Then
                    msg = listEx(0).Message
                Else
                    If listEx(listEx.Count - 2).Message.Equals("") Then
                        msg += listEx(listEx.Count - 1).Message
                    Else
                        msg = listEx(listEx.Count - 2).Message & vbNewLine
                        msg += "(" & listEx(listEx.Count - 1).Message & ")"
                    End If
                End If

            Else
                '全てのメッセージを表示する場合
                For Each s As Exception In listEx
                    If Not s.Message.Equals("") Then
                        msg += s.Message & vbNewLine
                    End If
                Next

            End If

            Return msg

        End Function

        ''' <summary>
        ''' "～で例外エラーが発生しました"というメッセージを取得する
        ''' </summary>
        ''' <param name="sf">スタックフレーム</param>
        ''' <returns>メッセージ</returns>
        Public Shared Function GetMethodNameMessaage(ByVal sf As StackFrame) As String

            Dim msg As String = String.Empty
            Dim methodName As String = sf.GetMethod.Name

            If methodName.Equals("") Then
                msg = "例外エラーが発生しました。"
            Else
                msg = methodName & "で例外エラーが発生しました。"
            End If

            Return msg

        End Function

        ''' <summary>
        ''' "～で例外エラーが発生しました"というメッセージを取得する
        ''' </summary>
        ''' <param name="met">メソッドオブジェクト</param>
        ''' <returns>メッセージ</returns>
        Public Shared Function GetSimpleExceptionMessaage(ByVal met As System.Reflection.MethodBase) As String

            Dim msg As New System.Text.StringBuilder

            Dim className As String = met.DeclaringType.FullName
            Dim methodName As String = met.Name

            If methodName.Equals("") Then
                msg.Append("例外エラーが発生しました。")
            Else
                msg.Append(className)
                msg.Append(".")
                msg.Append(methodName)
                msg.Append("で例外エラーが発生しました。")
            End If

            Return msg.ToString

        End Function

        ''' <summary>
        ''' エラーメッセージを表示する。
        ''' デバッグ時に、同じエラーメッセージだと表示場所が不明になる為、スタックフレームを指定して
        ''' どこで表示しているか分かるようにする。
        ''' </summary>
        ''' <param name="msg">メッセージ</param>
        ''' <param name="sf">スタックフレーム</param>
        Public Shared Sub Show(ByVal msg As String, ByVal sf As StackFrame)

            Dim sbMsg As New StringBuilder
            sbMsg.Append(msg)

            'デバッグ時、エラーメッセージの場所が分かる用にしておく
#If DEBUG Then

            Dim fileName As String = sf.GetFileName
            Dim pathApp As String = Application.StartupPath
            Dim pathRoot As String = pathApp.Replace("bin\Debug", "")
            fileName = fileName.Replace(pathRoot, "")

            sbMsg.Append(System.Environment.NewLine)
            sbMsg.Append(System.Environment.NewLine)
            sbMsg.Append(fileName)
            sbMsg.Append(" (")
            sbMsg.Append(sf.GetFileLineNumber)
            sbMsg.Append(")")

            Console.WriteLine(sbMsg.ToString())

#End If
            MessageBox.Show(sbMsg.ToString, "エラーメッセージ")

        End Sub

        Protected Overrides Sub Finalize()
            MyBase.Finalize()
        End Sub
    End Class

End Namespace

