import 'package:control_style/control_style.dart';
import 'package:flutter/material.dart';

import '../src/colors/colors.dart';

class TextFieldCustomWidget extends StatefulWidget {
  final TextEditingController? textEditingController;
  final label;
  final TextInputType? keyboardType;
  final focusNode;
  final bool? obscureText;
  final TextInputAction? textInputAction;
  final passwordField;
  final onFieldSubmitted;
  final fieldEnabled;
  final validator;
  final textStyle;
  final onChanged;
  final autofocus;
  final double? height;
  final fillColor;
  const TextFieldCustomWidget({super.key,this.fillColor,required this.height,this.autofocus,this.onChanged,this.textStyle,this.validator,this.fieldEnabled,this.onFieldSubmitted,this.passwordField,this.obscureText,this.textInputAction,this.textEditingController,this.keyboardType, this.label, this.focusNode,});

  @override
  State<TextFieldCustomWidget> createState() => _TextFieldCustomWidgetState();
}

class _TextFieldCustomWidgetState extends State<TextFieldCustomWidget> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.obscureText ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: TextFormField(
          autofocus: widget.autofocus,
          onChanged: widget.onChanged,
          enabled: widget.fieldEnabled,
          textInputAction: widget.textInputAction,
          onFieldSubmitted: (value) {
            if(widget.onFieldSubmitted!=null){
              widget.onFieldSubmitted();
            }
          },
          focusNode: widget.focusNode,
          keyboardType: widget.keyboardType,
          controller: widget.textEditingController,
          obscureText: _obscureText,
          style: widget.textStyle ??  const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontWeight: FontWeight.w400),
          cursorColor: AppColors.primaryColor,
          decoration: InputDecoration(
            hintText: widget.label,
            hintStyle: TextStyle(color: AppColors.whiteColor.withValues(alpha: 0.5),fontSize: 12),
            suffixIcon:widget.passwordField!=null?
            InkWell(
                hoverColor: Colors.transparent,
                highlightColor: Colors.transparent,
                focusColor: Colors.transparent,
                splashColor: Colors.transparent,
                onTap: () {
                  _obscureText = !_obscureText;
                  setState(() {});
                },
                child: _obscureText ? const Icon(Icons.visibility_off,color: AppColors.greyColor,) : const Icon(Icons.visibility,color: AppColors.greyColor)
            ):const Offstage(),
            label: Text(widget.label!),
            alignLabelWithHint: true,
            labelStyle:  TextStyle(color:AppColors.whiteColor.withValues(alpha: 0.5),fontSize: 12),
            floatingLabelBehavior: FloatingLabelBehavior.never,
            filled: widget.fillColor==null?true:false,
            fillColor: widget.fillColor==null?AppColors.greyColor.withValues(alpha: 0.2):null,
            contentPadding: EdgeInsets.symmetric(horizontal: 15.0,vertical: MediaQuery.orientationOf(context)==Orientation.portrait?15.0:0.0),
            errorStyle: const TextStyle(
                color: AppColors.redColor,
                fontSize: 11
            ),
            focusedErrorBorder: DecoratedInputBorder(
              child: OutlineInputBorder(
                borderSide:  BorderSide(width: 1,
                    color: Colors.transparent),
                borderRadius: BorderRadius.circular(8.0),
              ),
            ),
            errorBorder: DecoratedInputBorder(
              child: OutlineInputBorder(
                borderSide:  BorderSide(width: 1,
                    color: Colors.transparent),
                borderRadius: BorderRadius.circular(8.0),
              ),
            ),
            disabledBorder: DecoratedInputBorder(
              child: OutlineInputBorder(
                borderSide:  BorderSide(width: 1,
                    color: Colors.transparent),
                borderRadius: BorderRadius.circular(8.0),
              ),
            ),
            enabledBorder: DecoratedInputBorder(
              child: OutlineInputBorder(
                borderSide:  BorderSide(width: 1,
                    color: Colors.transparent),
                borderRadius: BorderRadius.circular(8.0),
              ),
            ),
            focusedBorder:  DecoratedInputBorder(
              child: OutlineInputBorder(
                borderSide:  BorderSide(width: 1,
                    color: Colors.transparent),
                borderRadius: BorderRadius.circular(8.0),
              ),
            ),
            border: DecoratedInputBorder(
              child: OutlineInputBorder(
                borderSide:  BorderSide(width: 1,
                    color: Colors.transparent),
                borderRadius: BorderRadius.circular(8.0),
              ),
            ),
          ),
          validator: widget.validator,
          autovalidateMode: AutovalidateMode.disabled
      ),
    );
  }
}
