Option Strict Off

Namespace DebugUtil

    ''' <summary>
    ''' デバッグ時にオブジェクトの値をコンソール出力するクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class Dw

#Region "変数"

        Private Shared beginMsg As String
        Private Shared endMsg As String
        Private Shared countMsg As String
        Private Shared index2 As Integer

#End Region

#Region "メイン処理"

        ''' <summary>
        ''' 出力
        ''' </summary>
        ''' <param name="obj">値を出力したいオブジェクト</param>
        ''' <remarks></remarks>
        Public Shared Sub Out(ByVal obj As Object)

            Try
                '開始処理
                BeginRun(obj)

                'メイン処理
                MainRun(obj)

                '終了処理
                EndRun()

            Catch ex As Exception
                Console.WriteLine("コンソール出力の際に例外エラーが発生しました。")
                Console.WriteLine(ex.Message)
            End Try

        End Sub

        '開始処理
        Private Shared Sub BeginRun(ByVal obj As Object)

            beginMsg = "---------- ▼出力開始 【 {0} 】 ----------"
            endMsg = "---------- ▲出力終了 【 {0} 】 ----------"
            countMsg = String.Empty

            'データ型をセットする
            beginMsg = String.Format(beginMsg, "型：" & obj.GetType.Name)
            Console.WriteLine(beginMsg)

        End Sub

        'メイン処理
        Private Shared Sub MainRun(ByVal obj As Object)
            '型の判別方法で、例えばジェネリックリストとディクショナリの判別などが困難な為、名前で判別している

            Try
                '■名前で判断する
                If obj.GetType.Name.IndexOf("[,]") >= 0 Then
                    '２次元配列
                    OutputData_2arr(obj)

                ElseIf obj.GetType.Name.IndexOf("List") >= 0 Then
                    'ジェネリックリスト
                    OutputData_List(obj, 1)

                ElseIf obj.GetType.Name.IndexOf("Dictionary") >= 0 Then
                    'ディクショナリ
                    OutputData_dictionary(obj)

                ElseIf obj.GetType.Name.IndexOf("RuntimeType") >= 0 Then
                    '列挙型
                    OutputData(DirectCast(obj, Type))

                ElseIf obj.GetType.Name.IndexOf("Exception") >= 0 Then
                    '例外
                    OutputData(DirectCast(obj, Exception))

                Else
                    '■型、親の型で判断する
                    If obj.GetType.BaseType Is GetType(Array) Then
                        '配列
                        OutputData(DirectCast(obj, Array))

                    ElseIf obj.GetType Is GetType(Hashtable) Then
                        'Hashtable
                        OutputData(DirectCast(obj, Hashtable))

                    ElseIf obj.GetType Is GetType(DataTable) Then
                        'データテーブル
                        OutputData(DirectCast(obj, DataTable))

                    ElseIf obj.GetType Is GetType(DataSet) Then
                        'データセット
                        OutputData(DirectCast(obj, DataSet))

                    ElseIf obj.GetType Is GetType(DataColumn) Then
                        'データカラム
                        OutputData(DirectCast(obj, DataColumn))

                    ElseIf obj.GetType Is GetType(Form) Then
                        'フォーム
                        OutputData(DirectCast(obj, Form))

                    ElseIf obj.GetType Is GetType(DataGridViewCell) Then
                        'セル
                        OutputData(DirectCast(obj, DataGridViewCell))

                    ElseIf obj.GetType Is GetType(TreeView) Then
                        'ツリービュー
                        OutputData(DirectCast(obj, TreeView))

                    ElseIf obj.GetType Is GetType(TreeNode) Then
                        'ツリーノード
                        OutputData(DirectCast(obj, TreeNode))

                    Else
                        Console.WriteLine("実装されていません")

                    End If
                End If

            Catch ex As Exception
                Console.WriteLine(ex.Message)
            End Try

        End Sub

        '終了処理
        Private Shared Sub EndRun()
            endMsg = String.Format(endMsg, countMsg)
            Console.WriteLine(endMsg)
            Console.WriteLine()
        End Sub

#End Region

#Region "System"

        '列挙型
        Private Overloads Shared Sub OutputData(ByVal wkTypes As System.Type)

            'Enumの数値
            Dim EnumNumber, count As Integer

            For Each EnumNumber In System.Enum.GetValues(wkTypes)
                Console.WriteLine(EnumNumber & "," & System.Enum.GetName(wkTypes, EnumNumber))
                count += 1
            Next

            countMsg = String.Format("件数：{0}", count.ToString())

        End Sub

        '例外
        Private Overloads Shared Sub OutputData(ByVal ex As Exception)

            If ex Is Nothing Then
                Console.WriteLine("パラメータがnothingです")
                Exit Sub
            End If

            Dim arrStackTrace As String() = Nothing
            If ex.StackTrace IsNot Nothing Then
                arrStackTrace = ex.StackTrace.Split(vbCr.ToCharArray)
            End If

            Console.WriteLine("【ex.Source:アセンブリ名称】")
            Console.WriteLine(ex.Source)
            Console.WriteLine("【ex.StackTrace:】")
            If ex.StackTrace IsNot Nothing Then
                For Each s As String In arrStackTrace
                    s = s.Replace(vbLf, String.Empty)
                    Console.WriteLine(s)
                Next
            End If
            Console.WriteLine("【ex.Message:エラーメッセージ】")
            Console.WriteLine(ex.Message)
            Console.WriteLine("【ex.HelpLink:】")
            Console.WriteLine(ex.HelpLink)
            Console.WriteLine("【ex.TargetSite:】")
            Console.WriteLine(ex.TargetSite)

            Console.WriteLine("【ex.Data】")
            For Each p As System.Collections.DictionaryEntry In ex.Data
                Console.WriteLine("〔Key〕  :" & p.Key.ToString())
                Console.WriteLine("〔Value〕:" & p.Value.ToString())
            Next

        End Sub

#End Region

#Region "System.Windows.Forms"

        'Form
        Private Overloads Shared Sub OutputData(ByVal form As Form)

            Dim level As Integer = 1
            Dim dicCtr As New Dictionary(Of Integer, Control)

            For Each ctr1 As System.Windows.Forms.Control In form.Controls
                Console.WriteLine("1:" & ctr1.Name & "(" & ctr1.GetType.ToString & ")")

                For Each ctr2 As System.Windows.Forms.Control In ctr1.Controls
                    Console.WriteLine("  2:" & ctr2.Name & "(" & ctr2.GetType.ToString & ")")

                    For Each ctr3 As System.Windows.Forms.Control In ctr2.Controls
                        Console.WriteLine("    3:" & ctr3.Name & "(" & ctr3.GetType.ToString & ")")

                        For Each ctr4 As System.Windows.Forms.Control In ctr3.Controls
                            Console.WriteLine("      4:" & ctr4.Name & "(" & ctr4.GetType.ToString & ")")
                        Next

                    Next

                Next

            Next
            countMsg = String.Format("")

        End Sub

        'DataGridViewCell
        Private Overloads Shared Sub OutputData(ByVal cell As DataGridViewCell)

            Try
                Console.WriteLine("RowIndex：" & cell.RowIndex)
                Console.WriteLine("ColumnIndex：" & cell.ColumnIndex)
                Console.WriteLine("ReadOnly：" & cell.ReadOnly)
                Console.WriteLine("Size.Height：" & cell.Size.Height)
                Console.WriteLine("Size.Width：" & cell.Size.Width)
                Console.WriteLine("Value：" & cell.Value)
                Console.WriteLine("ValueType.ToString：" & cell.ValueType.ToString)
                Console.WriteLine("Visible：" & cell.Visible)
                Console.WriteLine("GetType.Name：" & cell.GetType.Name)

            Catch ex As Exception
                MessageBox.Show(ex.Message)
            End Try

        End Sub

        'TreeView
        Private Overloads Shared Sub OutputData(ByVal tv As TreeView)

            Try
                KLib.DebugUtil.Dw.ShowMemberInfo(tv.Name, "tv.Name")
                KLib.DebugUtil.Dw.ShowMemberInfo(tv.Nodes.Count, "tv.Nodes.Count")
                Console.WriteLine("")

                For i As Integer = 0 To tv.Nodes.Count - 1
                    KLib.DebugUtil.Dw.ShowMemberInfo(i, "i")
                    OutputData(tv.Nodes(i))
                Next

            Catch ex As Exception
                MessageBox.Show(ex.Message)
            End Try

        End Sub

        'TreeNode
        Private Overloads Shared Sub OutputData(ByVal tn As TreeNode)

            Try
                'Level = 横(0はじまり)
                'Index = 縦(0はじまり)

                KLib.DebugUtil.Dw.ShowMemberInfo(tn.Level, "tn.Level")
                KLib.DebugUtil.Dw.ShowMemberInfo(tn.Index, "tn.Index")
                KLib.DebugUtil.Dw.ShowMemberInfo(tn.Name, "tn.Name")
                KLib.DebugUtil.Dw.ShowMemberInfo(tn.Text, "tn.Text")
                KLib.DebugUtil.Dw.ShowMemberInfo(tn.FullPath, "tn.FullPath")
                KLib.DebugUtil.Dw.ShowMemberInfo(tn.TreeView.Name, "tn.TreeView.Name")

                If tn.FirstNode Is Nothing Then
                    KLib.DebugUtil.Dw.ShowMemberInfo("オブジェクトなし", "tn.FirstNode.Name 子ノード")
                Else
                    KLib.DebugUtil.Dw.ShowMemberInfo(tn.FirstNode.Name, "tn.FirstNode.Name")
                End If

                If tn.LastNode Is Nothing Then
                    KLib.DebugUtil.Dw.ShowMemberInfo("オブジェクトなし", "tn.LastNode.Name 子ノード")
                Else
                    KLib.DebugUtil.Dw.ShowMemberInfo(tn.LastNode.Name, "tn.LastNode.Name")
                End If

                If tn.NextNode Is Nothing Then
                    KLib.DebugUtil.Dw.ShowMemberInfo("オブジェクトなし", "tn.NextNode.Name 同レベル")
                Else
                    KLib.DebugUtil.Dw.ShowMemberInfo(tn.NextNode.Name, "tn.NextNode.Name")
                End If

                If tn.Level = 0 Then
                    KLib.DebugUtil.Dw.ShowMemberInfo("level=0のParentはない", "tn.Parent.Name")
                Else
                    KLib.DebugUtil.Dw.ShowMemberInfo(tn.Parent.Name, "tn.Parent.Name")
                End If
                Console.WriteLine("")

            Catch ex As Exception
                MessageBox.Show(ex.Message)
            End Try

        End Sub

#End Region

#Region "System.Data"

        'SqlClient.SqlException
        Private Overloads Shared Sub OutputData(ByVal exception As System.Data.SqlClient.SqlException)

            Console.WriteLine(exception.Class.ToString())
            Console.WriteLine(exception.Number.ToString())
            Console.WriteLine(exception.ErrorCode.ToString())
            Console.WriteLine(exception.Message)

        End Sub

        'DataTable
        Private Overloads Shared Sub OutputData(ByVal dt As DataTable)

            Console.WriteLine("テーブル名：" & dt.TableName)

            For i As Integer = 0 To dt.Rows.Count - 1

                Console.WriteLine("●" & i + 1 & "行目")

                For j As Integer = 0 To dt.Columns.Count - 1
                    Console.WriteLine(dt.Columns(j).ToString & ":" & dt.Rows(i)(j).ToString())
                Next

            Next
            countMsg = String.Format("件数：{0}", dt.Rows.Count.ToString())

        End Sub

        'DataSet
        Private Overloads Shared Sub OutputData(ByVal ds As DataSet)

            Dim dt As DataTable

            For i As Integer = 0 To ds.Tables.Count - 1

                dt = ds.Tables(i)
                Console.WriteLine("テーブル名：" & ds.Tables(i).TableName)

                For j As Integer = 0 To dt.Rows.Count - 1

                    Console.WriteLine("●" & j + 1 & "行目")

                    For k As Integer = 0 To dt.Columns.Count - 1
                        Console.WriteLine(dt.Columns(k).ToString & ":" & dt.Rows(j)(k).ToString())
                    Next

                Next

                Console.WriteLine("■レコード件数： " & dt.Rows.Count & " 件です")

            Next

            countMsg = String.Format("テーブル件数：{0}", ds.Tables.Count.ToString())

        End Sub

        'DataColumn
        Private Overloads Shared Sub OutputData(ByVal dc As DataColumn)

            Console.WriteLine("ColumnName：" & dc.ColumnName)
            Console.WriteLine("DataType：" & dc.DataType.ToString)
            Console.WriteLine("MaxLength：" & dc.MaxLength)
            Console.WriteLine("Caption：" & dc.Caption)

        End Sub

#End Region

#Region "配列・コレクション"

        '配列
        Private Overloads Shared Sub OutputData(ByVal arr As Array)

            '通常の配列
            For i As Integer = 0 To arr.Length - 1
                Console.WriteLine(String.Format("{0}番目:{1}", i + 1, arr.GetValue(i).ToString()))
            Next

            countMsg = String.Format("件数：{0}", arr.Length.ToString())

        End Sub

        '２次元配列、ＣＳＶデータ
        Private Overloads Shared Sub OutputData_2arr(ByVal obj As Object)

            For r As Integer = 0 To UBound(obj, 1)
                For c As Integer = 0 To UBound(obj, 2)
                    Console.WriteLine(String.Format("{0}-{1}番目:{2}", r + 1, c + 1, obj(r, c).ToString()))
                Next
            Next

            countMsg = String.Format("行数：{0} 列数：{1}", UBound(obj, 1), UBound(obj, 2))

        End Sub

        'ジェネリックリスト
        Private Overloads Shared Sub OutputData_List(ByVal list As Object, ByVal level As Integer)

            Dim cntLine As Integer = 1
            Dim i As Integer = 0
            Dim strNo As String = String.Empty
            If level = 2 Then
                index2 += 1
            End If

            For Each obj As Object In list

                If obj.GetType Is GetType(String) _
                Or obj.GetType Is GetType(Integer) Then

                    If level = 2 Then
                        strNo = (index2).ToString() & "-" & (i + 1).ToString() & "番目:"
                    Else
                        strNo = (i + 1).ToString() & "番目:"
                    End If
                    Console.WriteLine(strNo & obj.ToString())
                    i += 1

                ElseIf obj.GetType.Name.IndexOf("[,]") >= 0 Then
                    '２次元配列
                    OutputData_2arr(obj)

                ElseIf obj.GetType.Name.IndexOf("List") >= 0 Then
                    'ジェネリックリスト
                    OutputData_List(obj, level + 1)

                ElseIf obj.GetType.Name.IndexOf("Dictionary") >= 0 Then
                    'ディクショナリ
                    OutputData_dictionary(obj)

                Else '■その他で判断する
                    If obj.GetType.BaseType Is GetType(Array) Then
                        '配列
                        OutputData(DirectCast(obj, Array))

                    Else
                        '未対応
                        Console.WriteLine("実装されていません")
                    End If
                End If

            Next

            countMsg = String.Format("件数：{0}", index2.ToString())

        End Sub

        'ディクショナリ
        Private Overloads Shared Sub OutputData_dictionary(ByVal obj As Object)

            Dim cnt As Integer = 1
            Dim msg1 As String = String.Empty
            Dim msg2 As String = String.Empty
            Dim msg3 As String = String.Empty
            Dim keyPair As Object

            If obj.GetType Is GetType(Dictionary(Of Integer, String)) Then
                keyPair = New KeyValuePair(Of Integer, String)
            ElseIf obj.GetType Is GetType(Dictionary(Of String, String)) Then
                keyPair = New KeyValuePair(Of String, String)
            ElseIf obj.GetType Is GetType(Dictionary(Of Integer, Integer)) Then
                keyPair = New KeyValuePair(Of Integer, Integer)
            ElseIf obj.GetType Is GetType(Dictionary(Of String, Integer)) Then
                keyPair = New KeyValuePair(Of String, Integer)
            Else
                Console.WriteLine("実装されていません")
                Exit Sub
            End If

            For Each keyPair In obj

                msg1 = String.Format("{0}番目:", cnt)
                msg2 = String.Format("key={0}:", keyPair.Key)
                msg3 = String.Format("val={0}", keyPair.Value)
                Console.WriteLine(msg1 & msg2 & msg3)
                cnt += 1

            Next

            countMsg = String.Format("件数：{0}", obj.Count.ToString())

        End Sub

        'Hashtable
        Private Overloads Shared Sub OutputData(ByVal ar As Hashtable)

            Dim i As Integer = 0
            Dim msg1 As String = String.Empty
            Dim msg2 As String = String.Empty
            Dim msg3 As String = String.Empty

            For Each key As Object In ar.Keys

                msg1 = String.Format("{0}番目:", i + 1)
                msg2 = String.Format("key={0}:", key.ToString())
                msg3 = String.Format("val={0}", ar.Item(key).ToString())
                Console.WriteLine(msg1 & msg2 & msg3)
                i += 1

            Next

            countMsg = String.Format("件数：{0}", i.ToString())

        End Sub

#End Region

#Region "Public Method"

        ''' <summary>
        ''' コンソール出力の整形ヴァージョン
        ''' </summary>
        ''' <param name="obj"></param>
        ''' <param name="name"></param>
        ''' <param name="spaceCount"></param>
        ''' <remarks></remarks>
        Public Shared Sub ShowMemberInfo(ByVal obj As Object, Optional ByVal name As String = "", Optional ByVal spaceCount As Short = 0)

            Try
                Dim info As New StringBuilder
                Dim sp As New StringBuilder

                For i As Integer = 0 To spaceCount - 1
                    sp.Append(" ")
                Next

                info.Append(sp.ToString())

                If name.Length > 0 Then
                    info.Append("【")
                    info.Append(name)
                    info.Append("】")
                End If

                If obj Is Nothing Then
                    info.Append("インスタンスに設定されていません")
                Else
                    info.Append(obj.ToString)
                End If

                Console.WriteLine(info.ToString)

            Catch ex As Exception
                MessageBox.Show(ex.Message)
            End Try

        End Sub


        '■メソッド情報

        'デリゲート
        Delegate Sub CallBackProc()

        'メソッド委託された時使用するデリゲート型の変数
        Private Shared m_proc As CallBackProc = Nothing

        ''' <summary>
        ''' デリゲート型にメソッドをセットする
        ''' </summary>
        Public Shared WriteOnly Property MethodInfo() As CallBackProc
            Set(ByVal value As CallBackProc)

                m_proc = value
                m_proc()
                ShowMethod()

            End Set
        End Property

        Public Shared WriteOnly Property MethodInfo(ByVal obj As Object) As CallBackProc
            Set(ByVal value As CallBackProc)
                m_proc = value

                Console.WriteLine(m_proc.ToString)
                Console.WriteLine(m_proc.Method.Name)

            End Set
        End Property


        Private Overloads Shared Sub ShowMethod()

            Console.WriteLine("◆メソッド情報出力 START")
            Console.WriteLine(m_proc.Method.Name)
            Console.WriteLine(m_proc.Method.MemberType)
            Console.WriteLine(m_proc.Method.ReflectedType)
            Console.WriteLine("◆メソッド情報出力 STOP")

        End Sub

#End Region

    End Class

End Namespace
