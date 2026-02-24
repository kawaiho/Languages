'Imports DataDynamics.ActiveReports

Namespace Util

    ''' <summary>
    ''' 表示に関するクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class DisplayUtil

        Public Enum 表記フォーマット
            指定なし
            数値＿桁区切り
            郵便番号＿ハイフン有
            日付
        End Enum

        Public Enum データ型
            文字列
            数値
            日付
            その他
        End Enum

        ''' <summary>
        ''' アイテムデータをコントロールに表示する。
        ''' </summary>
        ''' <param name="targetObj">
        ''' テキストボックス、ラベル
        ''' アクティブレポートのテキストボックス、ラベル
        ''' </param>
        ''' <param name="item">
        ''' DataGridViewTextBoxCell = Grid.Item(テーブルの列名, 行№),
        ''' DataGridViewTextBoxCell.Value = Grid.Item(テーブルの列名, 行№).Value,
        ''' C1TrueDBGrid.Item(, 行№, テーブルの列名)
        ''' String型,数値型,
        ''' DataRow.Item(テーブルの列名)
        ''' </param>
        ''' <param name="displayFormat">フォーマットの選択</param>
        ''' <param name="strUserFormat">指定フォーマット</param>
        ''' <param name="addString">文字列の後ろに付け加えたい文字列</param>
        ''' <param name="removeString">取り除きたい文字列</param>
        Public Shared Sub ItemValue( _
             ByVal targetObj As Object _
           , ByVal item As Object _
           , Optional ByVal displayFormat As 表記フォーマット = 表記フォーマット.指定なし _
           , Optional ByVal strUserFormat As String = "" _
           , Optional ByVal addString As String = "" _
           , Optional ByVal removeString As String = "" _
         )

            Try
                Dim strDisplay As String = String.Empty
                Dim item_var As Object = Nothing

                If item Is Nothing OrElse TypeOf item_var Is DBNull Then
                    strDisplay = ""
                Else
                    'DataGridView.Item は DataGridViewTextBoxCell だが
                    'C1TrueDBGrid.Item は データ型
                    'でオブジェクトの種類が違うので以下のようにしている
                    If item.GetType Is GetType(DataGridViewTextBoxCell) Then
                        item_var = DirectCast(item, DataGridViewTextBoxCell).Value
                    Else
                        item_var = item
                    End If

                    Dim itemType As データ型 = GetDataType(item_var)

                    Select Case displayFormat
                        Case 表記フォーマット.指定なし
                            strDisplay = item_var.ToString

                        Case 表記フォーマット.数値＿桁区切り
                            If itemType = データ型.数値 Then
                                If strUserFormat.Equals("") Then
                                    strDisplay = CLng(item_var).ToString("#,##0")
                                Else
                                    strDisplay = CLng(item_var).ToString(strUserFormat)
                                End If
                            Else
                                strDisplay = item_var.ToString
                            End If

                        Case 表記フォーマット.日付
                            Dim c As New Util.String.Conversion

                            If itemType = データ型.日付 Then
                                If strUserFormat.Equals("") Then
                                    strDisplay = DirectCast(item_var, DateTime).ToString("yyyy/MM/dd")
                                Else
                                    strDisplay = DirectCast(item_var, DateTime).ToString(strUserFormat)
                                End If

                            ElseIf (itemType = データ型.文字列) Or (itemType = データ型.数値) Then
                                'データ型が文字列の場合、数値のみが前提
                                Try
                                    Dim myDate As Date = c.GetDate(item_var.ToString)

                                    If strUserFormat.Equals("") Then
                                        strDisplay = myDate.ToString("yyyy/MM/dd")
                                    Else
                                        strDisplay = myDate.ToString(strUserFormat)
                                    End If

                                Catch ex As Exception
                                    '数値以外の文字列が含まれていたら、変換しないで返す
                                    strDisplay = item_var.ToString
                                End Try

                            Else
                                strDisplay = item_var.ToString

                            End If

                        Case 表記フォーマット.郵便番号＿ハイフン有
                            If item_var.ToString().Equals("") Then
                                strDisplay = ""
                            Else
                                strDisplay = Format$(CLng(item_var), "000-0000")
                            End If

                    End Select

                    If addString.Length > 0 Then
                        strDisplay = strDisplay & addString
                    End If

                    If removeString.Length > 0 Then
                        strDisplay = strDisplay.Replace(removeString, "")
                    End If

                End If

                If TypeOf targetObj Is Windows.Forms.Control Then
                    DirectCast(targetObj, Windows.Forms.Control).Text = strDisplay

                    'ElseIf TypeOf targetObj Is DataDynamics.ActiveReports.TextBox Then
                    '    DirectCast(targetObj, DataDynamics.ActiveReports.TextBox).Text = strDisplay

                    'ElseIf TypeOf targetObj Is DataDynamics.ActiveReports.Label Then
                    '    DirectCast(targetObj, DataDynamics.ActiveReports.Label).Text = strDisplay

                Else
                    Throw New Exception("未対応のオブジェクトです。")

                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        Public Shared Function GetDataType(ByVal item As Object) As データ型

            Try
                Dim rtnType As データ型

                Select Case True
                    Case item.GetType Is GetType(String)
                        '文字列
                        rtnType = データ型.文字列

                    Case item.GetType Is GetType(DateTime)
                        '日付
                        rtnType = データ型.日付

                    Case item.GetType Is GetType(Decimal) _
                        , item.GetType Is GetType(Double) _
                        , item.GetType Is GetType(Int16) _
                        , item.GetType Is GetType(Int32) _
                        , item.GetType Is GetType(Int64)

                        '数値
                        rtnType = データ型.数値

                    Case Else
                        '未対応
                        rtnType = データ型.その他

                        'Console.WriteLine(item.GetType.ToString)

                End Select

                Return rtnType

            Catch ex As Exception
                Throw ex
            End Try

        End Function

    End Class

End Namespace
