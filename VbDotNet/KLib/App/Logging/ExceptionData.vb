Imports System.Text.RegularExpressions

Namespace App.Logging

    ''' <summary>
    ''' 例外データをログ出力用に加工するクラス
    ''' </summary>
    ''' <remarks>
    ''' *.pdb(Program Debug Database)ファイルが無い環境では、ファイル名は取得できない
    ''' </remarks>
    Public Class ExceptionData

#Region "変数"

        Private _Ex As Exception
        '件数
        Private _Count As Integer
        '例外
        Private _ListEx As List(Of Exception)

        '例外メッセージ
        Private _ExceptionMessage As String

        'メソッド名
        Private _ListMethod As List(Of String)
        Private _MethodFlow As String
        Private _MethodFlow_line As String

        'ファイル名
        Private _ListFile As List(Of String)
        Private _FileFlow As String
        Private _FileFlow_line As String

        '自前メッセージ
        Private _ListMessage As List(Of String)
        Private _MessageFlow As String
        Private _MessageFlow_line As String

        '例外データ
        Private _ListExData As List(Of String)
        Private _ExDataFlow As String
        Private _ExDataFlow_line As String

#End Region

#Region "プロパティ"

        '件数
        Public ReadOnly Property Count() As Integer
            Get
                Return _Count
            End Get
        End Property

        '例外メッセージ
        Public ReadOnly Property ExceptionMessage() As String
            Get
                Return _ExceptionMessage
            End Get
        End Property

        'メソッド名
        Public ReadOnly Property ListMethod() As List(Of String)
            Get
                Return _ListMethod
            End Get
        End Property
        Public ReadOnly Property MethodFlow() As String
            Get
                Return _MethodFlow
            End Get
        End Property
        Public ReadOnly Property MethodFlow_line() As String
            Get
                Return _MethodFlow_line
            End Get
        End Property

        'ファイル名
        Public ReadOnly Property ListFile() As List(Of String)
            Get
                Return _ListFile
            End Get
        End Property
        Public ReadOnly Property FileFlow() As String
            Get
                Return _FileFlow
            End Get
        End Property
        Public ReadOnly Property FileFlow_line() As String
            Get
                Return _FileFlow_line
            End Get
        End Property

        '自前メッセージ
        Public ReadOnly Property ListMessage() As List(Of String)
            Get
                Return _ListMessage
            End Get
        End Property
        Public ReadOnly Property MessageFlow() As String
            Get
                Return _MessageFlow
            End Get
        End Property
        Public ReadOnly Property MessageFlow_line() As String
            Get
                Return _MessageFlow_line
            End Get
        End Property

        '例外データ
        Public ReadOnly Property ListExData() As List(Of String)
            Get
                Return _ListExData
            End Get
        End Property
        Public ReadOnly Property ExDataFlow() As String
            Get
                Return _ExDataFlow
            End Get
        End Property
        Public ReadOnly Property ExDataFlow_line() As String
            Get
                Return _ExDataFlow_line
            End Get
        End Property

#End Region

#Region "コンストラクタ"

        Public Sub New(ByVal e As Exception)
            _Ex = e

            _ListEx = New List(Of Exception)
            _ListMethod = New List(Of String)
            _ListFile = New List(Of String)
            _ListMessage = New List(Of String)
            _ListExData = New List(Of String)

            MakeListEx()
            _Count = _ListEx.Count
            MakeListAll()
            MakeFlowAll()

            'DebugUtil.Dw.ShowMemberInfo(_MethodFlow_line, "メソッド名", 4)
            'DebugUtil.Dw.ShowMemberInfo(_FileFlow_line, "ファイル名", 4)
            'DebugUtil.Dw.ShowMemberInfo(_MessageFlow_line, "自前メッセージ", 4)
            'DebugUtil.Dw.ShowMemberInfo(_ExDataFlow_line, "例外データ", 4)

        End Sub

#End Region

#Region "Private"

        ''' <summary>
        ''' 例外コレクションを作成
        ''' </summary>
        ''' <remarks></remarks>
        Private Sub MakeListEx()

            Dim tempEx As Exception = Nothing

            tempEx = _Ex

            While True

                _ListEx.Add(tempEx)

                If tempEx.InnerException IsNot Nothing Then
                    tempEx = tempEx.InnerException

                Else
                    Exit While

                End If

            End While

        End Sub

        ''' <summary>
        ''' 例外コレクションからスタックトレースのフローを作成
        ''' </summary>
        ''' <remarks></remarks>
        Private Sub MakeFlowAll()

            Dim tmpFlow As New System.Text.StringBuilder
            Dim strNo As String = String.Empty

            For i As Integer = 0 To _ListEx.Count - 1

                strNo = "[" & i + 1 & "]"

                'メソッド名
                _MethodFlow += strNo & _ListMethod(i)
                _MethodFlow_line += strNo & _ListMethod(i) & System.Environment.NewLine

                'ファイル名
                _FileFlow += strNo & _ListFile(i)
                _FileFlow_line += strNo & _ListFile(i) & System.Environment.NewLine

                '例外メッセージ
                _MessageFlow += strNo & _ListMessage(i)
                _MessageFlow_line += strNo & _ListMessage(i) & System.Environment.NewLine

                '例外追加情報
                _ExDataFlow += strNo & _ListExData(i)
                _ExDataFlow_line += strNo & _ListExData(i) & System.Environment.NewLine

            Next

        End Sub

        ''' <summary>
        ''' 例外コレクションから各種データリストを作成
        ''' </summary>
        ''' <remarks></remarks>
        Private Sub MakeListAll()

            '例外追加情報
            Dim noExData As Integer
            Dim tmpExData As New System.Text.StringBuilder

            'ファイル名、メソッド名
            Dim arrStackTrace As String() = Nothing
            Dim strMethod As String = String.Empty
            Dim strFile As String = String.Empty
            Dim temp As String = String.Empty
            Dim tmpSb As New System.Text.StringBuilder

            Dim incList As Integer

            '他とインデックスを合わす為に追加しておく
            _ListMessage.Add("")
            _ListExData.Add("")

            For Each nowEx As Exception In _ListEx

                incList += 1

                '----------------------------------------
                '例外メッセージ
                '----------------------------------------
                If incList = _ListEx.Count Then
                    tmpSb.Append(nowEx.Message)
                    Dim i As Integer = 1
                    For Each p As System.Collections.DictionaryEntry In nowEx.Data
                        If i = 1 Then
                            tmpSb.Append(vbNewLine)
                            tmpSb.Append("  (自作の追加情報)")
                        End If
                        tmpSb.Append(vbNewLine)
                        tmpSb.Append("(")
                        tmpSb.Append(i)
                        tmpSb.Append(")")
                        tmpSb.Append("〔Key〕")
                        tmpSb.Append(p.Key.ToString())
                        tmpSb.Append("〔Value〕")
                        tmpSb.Append(p.Value.ToString())
                        i += 1
                    Next
                    _ExceptionMessage = tmpSb.ToString()
                    tmpSb.Length = 0

                Else
                    _ListMessage.Add(nowEx.Message)
                End If

                '----------------------------------------
                '例外追加情報
                '----------------------------------------
                'If incList <> _ListEx.Count Then

                If nowEx.Data IsNot Nothing Then

                    noExData = 1
                    tmpExData.Length = 0

                    For Each p As System.Collections.DictionaryEntry In nowEx.Data

                        tmpExData.Append("(")
                        tmpExData.Append(noExData)
                        tmpExData.Append(")")

                        tmpExData.Append("[Key]")
                        If p.Key IsNot Nothing Then
                            tmpExData.Append(p.Key.ToString())
                        End If

                        tmpExData.Append("[Value]")
                        If p.Value IsNot Nothing Then
                            tmpExData.Append(p.Value.ToString())
                        End If

                        noExData += 1
                    Next

                    _ListExData.Add(tmpExData.ToString)

                Else
                    _ListExData.Add("")
                End If

                'End If

                '----------------------------------------
                'ファイル名、メソッド名
                '----------------------------------------
                If nowEx.StackTrace IsNot Nothing Then

                    'まずは改行コードで分解して配列に格納
                    arrStackTrace = nowEx.StackTrace.Split(vbCr.ToCharArray)

                    '最後のスタックトレースを取り出す
                    Dim target As String = arrStackTrace(arrStackTrace.Length - 1)

                    '■メソッド
                    '検索の最初に引っかかった場所がメソッドと判断
                    strMethod = Regex.Match(target, "場所.*\)").Value()

                    '"場所"と前後のスペースを削除
                    strMethod = Regex.Replace(strMethod, "\ *場所 *", "")

                    _ListMethod.Add(strMethod)

                    '■ファイル
                    'メソッド部分を取り除く
                    temp = target.Replace(strMethod, "")

                    '場所以下はファイル名と判断
                    strFile = Regex.Match(temp, "場所.*$").Value()

                    '"場所"と前後のスペースを削除
                    strFile = Regex.Replace(strFile, "\ *場所 *", "")

                    _ListFile.Add(strFile)

                Else
                    _ListMethod.Add("")
                    _ListFile.Add("")
                End If

            Next

            '_ListMethod(0)はメソッドフローの頂点にいるメソッド名
            If _ListMessage(0).Equals("") Then
                _ListMessage(0) = _ListMethod(0) & "で例外エラーが発生しました。"
            End If

        End Sub

#End Region

    End Class

End Namespace
