Namespace InputCheck

    ''' <summary>
    ''' System.Web.UI.WebControls.TextBoxの入力チェッククラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class TextBoxInputCheck

        '--------------------------------------------
        '列挙型
        '--------------------------------------------
        ''' <summary>
        ''' 入力フォーマット
        ''' </summary>
        ''' <remarks></remarks>
        Enum Format
            alphaHalf
            alphaNum
            dateF
            dateTime
            free
            numeric
            numericHalf
            post
            appoint
        End Enum

        ''' <summary>
        ''' エラーメッセージのセット区分
        ''' </summary>
        ''' <remarks></remarks>
        Enum ErrorMessgeKB
            all
            one
        End Enum

#Region "アイテムクラス"

        ''' <summary>
        ''' チェック対象のコントロール用
        ''' </summary>
        ''' <remarks></remarks>
        Public Class Item

            Public Section As Int16
            Public TextBoxControl As TextBox
            Public Length As Int32
            Public IsEssential As Boolean
            Public InputFormat As Format
            Public ArrayChar As Char()

            ''' <summary>
            ''' チェック対象のテキストボックスを追加
            ''' </summary>
            ''' <param name="aSection">画面のセクション</param>
            ''' <param name="aTextBoxControl">テキストボックス</param>
            ''' <param name="aLength">バイトの長さ</param>
            ''' <param name="aIsEssential">必須かどうか</param>
            ''' <param name="aInputType">フォーマット</param>
            ''' <param name="arrChar">入力を許す文字列</param>
            ''' <remarks></remarks>
            Public Sub New(ByVal aSection As Int16, ByVal aTextBoxControl As TextBox, ByVal aLength As Int32, ByVal aIsEssential As Boolean, ByVal aInputType As Format, Optional ByVal arrChar As Char() = Nothing)

                Section = aSection
                TextBoxControl = aTextBoxControl

                Select Case aInputType
                    Case Format.dateF, Format.dateTime, Format.post
                        Length = -1
                    Case Else
                        Length = aLength
                End Select

                Select Case aInputType
                    Case Format.appoint
                        ArrayChar = arrChar
                End Select

                IsEssential = aIsEssential
                InputFormat = aInputType

            End Sub

        End Class

        ''' <summary>
        ''' エラーアイテム用のクラス
        ''' </summary>
        ''' <remarks></remarks>
        Public Class ErrorItem

            Public TextBoxControl As TextBox
            Private _IsEssentialErr As Boolean = False
            Private _IsLengthErr As Boolean = False
            Private _IsFormatErr As Boolean = False
            Private _ErrorMessage As String = String.Empty

            ''' <summary>
            ''' テキストボックス
            ''' </summary>
            ''' <param name="aTextBoxControl"></param>
            ''' <remarks></remarks>
            Public Sub New(ByVal aTextBoxControl As TextBox)

                TextBoxControl = aTextBoxControl

            End Sub

            ''' <summary>
            ''' 必須指定で未入力ならエラー
            ''' </summary>
            ''' <value></value>
            ''' <returns></returns>
            ''' <remarks></remarks>
            Public Property IsEssentialError() As Boolean
                Get
                    Return _IsEssentialErr
                End Get
                Set(ByVal value As Boolean)
                    _IsEssentialErr = value
                End Set
            End Property

            ''' <summary>
            ''' 指定のバイト数を超える場合エラー
            ''' </summary>
            ''' <value></value>
            ''' <returns></returns>
            ''' <remarks></remarks>
            Public Property IsLengthErr() As Boolean
                Get
                    Return _IsLengthErr
                End Get
                Set(ByVal value As Boolean)
                    _IsLengthErr = value
                End Set
            End Property

            ''' <summary>
            ''' 指定のフォーマットでない場合エラー
            ''' </summary>
            ''' <value></value>
            ''' <returns></returns>
            ''' <remarks></remarks>
            Public Property IsFormatErr() As Boolean
                Get
                    Return _IsFormatErr
                End Get
                Set(ByVal value As Boolean)
                    _IsFormatErr = value
                End Set
            End Property

            ''' <summary>
            ''' エラーメッセージ
            ''' </summary>
            ''' <value></value>
            ''' <returns></returns>
            ''' <remarks>必須チェック、文字列の長さ、フォーマットの順にチェックしている為、最初に見つかったエラーメッセージのみ保持</remarks>
            Public Property ErrorMessage() As String
                Get
                    Return _ErrorMessage
                End Get
                Set(ByVal value As String)
                    _ErrorMessage = value
                End Set
            End Property

        End Class

#End Region

        Private _IsSetFocus As Boolean = False
        Private _IsContinueToCheck As Boolean = True
        Private _DefaultColor As System.Drawing.Color = System.Drawing.SystemColors.Window
        Private _EssentialErrorColor As System.Drawing.Color = Drawing.Color.Red
        Private _LengthErrorColor As System.Drawing.Color = Drawing.Color.Red
        Private _FormatErrorColor As System.Drawing.Color = Drawing.Color.Red

        ''' <summary>
        ''' チェックするアイテム
        ''' </summary>
        ''' <remarks></remarks>
        Public Items As New List(Of Item)

        ''' <summary>
        ''' エラーアイテム
        ''' </summary>
        ''' <remarks></remarks>
        Public ErrorItems As New List(Of ErrorItem)

        ''' <summary>
        ''' エラー発生時にフォーカスをセットするかどうか
        ''' </summary>
        ''' <remarks></remarks>
        Property IsSetFocus As Boolean
            Set(ByVal value As Boolean)
                _IsSetFocus = value
            End Set
            Get
                Return _IsSetFocus
            End Get
        End Property

        ''' <summary>
        ''' エラーがあったときにチェックを続けるかどうか
        ''' </summary>
        ''' <remarks></remarks>
        Property IsContinueToCheck As Boolean
            Set(ByVal value As Boolean)
                _IsContinueToCheck = value
            End Set
            Get
                Return _IsContinueToCheck
            End Get
        End Property

        ''' <summary>
        ''' テキストボックスのデフォルトのバックカラー
        ''' </summary>
        ''' <remarks></remarks>
        Property DefaultColor As System.Drawing.Color
            Set(ByVal value As System.Drawing.Color)
                _DefaultColor = value
            End Set
            Get
                Return _DefaultColor
            End Get
        End Property

        ''' <summary>
        ''' 必須チェックエラー時のテキストボックスのバックカラー
        ''' </summary>
        ''' <remarks></remarks>
        Property EssentialErrorColor As System.Drawing.Color
            Set(ByVal value As System.Drawing.Color)
                _EssentialErrorColor = value
            End Set
            Get
                Return _EssentialErrorColor
            End Get
        End Property

        ''' <summary>
        ''' 長さチェックエラー時のテキストボックスのバックカラー
        ''' </summary>
        ''' <remarks></remarks>
        Property LengthErrorColor As System.Drawing.Color
            Set(ByVal value As System.Drawing.Color)
                _LengthErrorColor = value
            End Set
            Get
                Return _LengthErrorColor
            End Get
        End Property

        ''' <summary>
        ''' ファーマットチェックエラー時のテキストボックスのバックカラー
        ''' </summary>
        ''' <remarks></remarks>
        Property FormatErrorColor As System.Drawing.Color
            Set(ByVal value As System.Drawing.Color)
                _FormatErrorColor = value
            End Set
            Get
                Return _FormatErrorColor
            End Get
        End Property

        ''' <summary>
        ''' チェック対象のアイテムを追加する
        ''' </summary>
        ''' <param name="aItem"></param>
        ''' <remarks></remarks>
        Public Sub AddItem(ByVal aItem As Item)

            If Items Is Nothing Then
                Items = New List(Of Item)
            End If

            Items.Add(aItem)

        End Sub

        ''' <summary>
        ''' エラーチェックをする
        ''' </summary>
        ''' <param name="itemName">対象のアイテム名</param>
        ''' <returns>エラーが有ればFalseを返す</returns>
        ''' <remarks></remarks>
        Public Function Check(ByVal itemName As String) As Boolean

            Dim errItem As ErrorItem = Nothing
            Dim textBox As TextBox = Nothing
            Dim isFormatErr As Boolean = False

            '全てのエラーアイテムをクリア
            ErrorItems.Clear()

            For Each item As Item In Items

                If itemName.Equals(item.TextBoxControl.Name) Then
                    'バックカラーをデフォルトの色にしておく
                    item.TextBoxControl.BackColor = _DefaultColor

                    '必須チェック
                    If item.IsEssential Then
                        If item.TextBoxControl.Text.Length = 0 Then

                            If errItem Is Nothing Then
                                errItem = New ErrorItem(item.TextBoxControl)
                            End If

                            errItem.IsEssentialError = True
                            errItem.TextBoxControl.BackColor = EssentialErrorColor
                            errItem.ErrorMessage = KConst.Message.InputError.MSG001

                        End If
                    End If

                    'バイト数チェック
                    If item.Length >= 0 Then
                        If Util.StringInformation.GetByteLength(item.TextBoxControl.Text) > item.Length Then

                            If errItem Is Nothing Then
                                errItem = New ErrorItem(item.TextBoxControl)
                                errItem.TextBoxControl.BackColor = LengthErrorColor
                                errItem.ErrorMessage = String.Format(KConst.Message.InputErrorArg.MSG001, item.Length)
                            End If

                            errItem.IsLengthErr = True

                        End If
                    End If

                    'フォーマットチェック（入力があった場合のみチェックする）
                    If item.TextBoxControl.Text.Length > 0 Then
                        CheckFormatError(Format.dateF, item, errItem)
                    End If

                    'エラー判定
                    If errItem Is Nothing Then
                        Return True
                    Else
                        ErrorItems.Add(errItem)

                        If _IsSetFocus Then
                            ErrorItems(0).TextBoxControl.Focus()
                        End If

                        Return False

                    End If

                End If

            Next

        End Function

        ''' <summary>
        ''' エラーチェックをする
        ''' </summary>
        ''' <param name="aSection">対象のフォームのセクション</param>
        ''' <returns>エラーが有ればFalseを返す</returns>
        ''' <remarks></remarks>
        Public Function Check(ByVal aSection As Int16) As Boolean

            Dim errItem As ErrorItem = Nothing
            Dim textBox As TextBox = Nothing
            Dim isFormatErr As Boolean = False

            'エラーアイテムをクリア
            ErrorItems.Clear()

            'アイテムがセットされてないならTrueを返す
            If Items.Count = 0 Then
                Return True
            End If

            'バックカラーをデフォルトの色にしておく
            For Each item As Item In Items
                item.TextBoxControl.BackColor = _DefaultColor
            Next

            For Each item As Item In Items

                If item.Section = aSection Then

                    '必須チェック
                    If item.IsEssential Then
                        If item.TextBoxControl.Text.Length = 0 Then

                            If errItem Is Nothing Then
                                errItem = New ErrorItem(item.TextBoxControl)
                            End If

                            errItem.IsEssentialError = True
                            errItem.TextBoxControl.BackColor = EssentialErrorColor
                            errItem.ErrorMessage = KConst.Message.InputError.MSG001

                        End If
                    End If

                    'バイト数チェック
                    If item.Length >= 0 Then
                        If Util.StringInformation.GetByteLength(item.TextBoxControl.Text) > item.Length Then

                            If errItem Is Nothing Then
                                errItem = New ErrorItem(item.TextBoxControl)
                                errItem.TextBoxControl.BackColor = LengthErrorColor
                                errItem.ErrorMessage = String.Format(KConst.Message.InputErrorArg.MSG001, item.Length)
                            End If

                            errItem.IsLengthErr = True

                        End If
                    End If

                    'フォーマットチェック（入力があった場合のみチェックする）
                    If item.TextBoxControl.Text.Length > 0 Then
                        CheckFormatError(Format.dateF, item, errItem)
                    End If

                    If errItem IsNot Nothing Then

                        ErrorItems.Add(errItem)

                        If Not _IsContinueToCheck Then
                            Exit For
                        End If

                        errItem = Nothing

                    End If

                End If

            Next

            'エラー判定
            If (ErrorItems.Count > 0) Then
                If _IsSetFocus Then
                    ErrorItems(0).TextBoxControl.Focus()
                End If

                Return False

            Else
                Return True

            End If

        End Function

        ''' <summary>
        ''' エラーメッセージを取得
        ''' </summary>
        ''' <param name="kb">all = 全てのエラーメッセージ（改行つき）, one = 最初のエラーメッセージのみ</param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function GetErrorMessage(ByVal kb As ErrorMessgeKB) As String

            Dim msg As New StringBuilder
            Dim cnt As Integer = 1

            For Each item As ErrorItem In ErrorItems

                If cnt > 1 Then
                    msg.AppendLine("")
                End If
                msg.Append(item.ErrorMessage)
                'msg.Append("<br />")
                If kb = ErrorMessgeKB.one Then
                    Exit For
                End If

                cnt += 1
            Next

            Return msg.ToString()

        End Function

        ''' <summary>
        ''' 入力フォーマットの日本語名
        ''' </summary>
        ''' <param name="itemName"></param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function GetFormatComment(ByVal itemName As String) As String

            Dim msg As New StringBuilder

            For Each Item As Item In Items
                If itemName.Equals(Item.TextBoxControl.Name) Then
                    Select Case Item.InputFormat
                        Case Format.alphaHalf
                            msg.Append("半角アルファベット")
                        Case Format.alphaNum
                            msg.Append("アルファベットまたは数字")
                        Case Format.numeric
                            msg.Append("数字のみ")
                        Case Format.numericHalf
                            msg.Append("半角数字のみ")
                        Case Format.free
                            msg.Append("入力値制限なし")
                        Case Format.dateF
                            msg.Append("日付")
                        Case Format.dateTime
                            msg.Append("日時")
                        Case Format.post
                            msg.Append("郵便番号")
                        Case Format.appoint
                            Dim i As Integer = 0

                            For Each ch As Char In Item.ArrayChar
                                If i > 0 Then
                                    msg.Append(",")
                                End If

                                msg.Append(ch.ToString())
                                i += 1
                            Next

                    End Select
                End If
            Next

            Return msg.ToString

        End Function


        '--------------------------------------------
        'Private Method
        '--------------------------------------------

        'フォーマットエラーのチェック
        Private Sub CheckFormatError(ByVal format As Format, ByRef item As Item, ByRef errItem As ErrorItem)

            Dim text As String = item.TextBoxControl.Text
            Dim isNew As Boolean

            Select Case item.InputFormat
                Case format.dateF
                    If Not IsDate(item.TextBoxControl.Text) Then
                        SetFormatErrItem(item, errItem, isNew)
                        If isNew Then
                            errItem.ErrorMessage = KConst.Message.FormatError.MSG001
                        End If
                    End If

                Case format.dateTime
                    If Not System.Text.RegularExpressions.Regex.IsMatch(text, KConst.Regex.DATETIME) Then
                        '念のため
                        If Not IsDate(text) Then
                            SetFormatErrItem(item, errItem, isNew)
                            If isNew Then
                                errItem.ErrorMessage = KConst.Message.FormatError.MSG002
                            End If
                        End If
                    End If

                Case format.numericHalf
                    If Not System.Text.RegularExpressions.Regex.IsMatch(text, KConst.Regex.NUMERIC_HALF) Then
                        SetFormatErrItem(item, errItem, isNew)
                        If isNew Then
                            errItem.ErrorMessage = KConst.Message.InputError.MSG002
                        End If
                    End If

                Case format.numeric
                    If Not System.Text.RegularExpressions.Regex.IsMatch(text, KConst.Regex.NUMERIC) Then
                        SetFormatErrItem(item, errItem, isNew)
                        If isNew Then
                            errItem.ErrorMessage = KConst.Message.InputError.MSG003
                        End If
                    End If

                Case format.alphaHalf
                    If Not System.Text.RegularExpressions.Regex.IsMatch(text, KConst.Regex.ALPHA_HALF) Then
                        SetFormatErrItem(item, errItem, isNew)
                        If isNew Then
                            errItem.ErrorMessage = KConst.Message.InputError.MSG004
                        End If
                    End If

                Case format.alphaNum
                    If Not System.Text.RegularExpressions.Regex.IsMatch(text, KConst.Regex.ALPHA_NUMERIC_HALF) Then
                        SetFormatErrItem(item, errItem, isNew)
                        If isNew Then
                            errItem.ErrorMessage = KConst.Message.InputError.MSG005
                        End If
                    End If

                Case format.post
                    If Not System.Text.RegularExpressions.Regex.IsMatch(text, KConst.Regex.POST) Then
                        SetFormatErrItem(item, errItem, isNew)
                        If isNew Then
                            errItem.ErrorMessage = KConst.Message.FormatError.MSG003
                        End If
                    End If

                Case format.appoint

                    Dim s As String = String.Empty
                    Dim found As Boolean = False

                    For i As Integer = 0 To text.Length - 1

                        s = text.Substring(i, 1)
                        found = False

                        For Each ch As Char In item.ArrayChar
                            If s.IndexOf(ch) >= 0 Then
                                found = True
                                Exit For
                            End If
                        Next

                        If Not found Then
                            SetFormatErrItem(item, errItem, isNew)
                            If isNew Then
                                errItem.ErrorMessage = KConst.Message.InputError.MSG006
                            End If
                        End If

                    Next

                Case Else

            End Select

        End Sub

        'フォーマットエラーのアイテムをセット
        Private Sub SetFormatErrItem(ByRef item As Item, ByRef errItem As ErrorItem, ByRef isNew As Boolean)

            If errItem Is Nothing Then
                errItem = New ErrorItem(item.TextBoxControl)
                errItem.TextBoxControl.BackColor = FormatErrorColor
                isNew = True
            End If

            errItem.IsFormatErr = True

        End Sub




    End Class

End Namespace
