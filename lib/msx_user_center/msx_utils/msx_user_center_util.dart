class MSXUserCenterUtil {
  ///隐藏用户名中间几位数
  static String getHideVisibleName(String? userName,{String? countryCode,bool visible = true}) {
    if (userName == null) {
      return '';
    }
    if (visible) {
      if (userName.contains('@') == true) {
        return userName;
      } else {
       return
        '+$countryCode $userName';
      }
    }
    String name = '';
    if (userName.contains('@')) {
      if (userName.split('@')[0].length > 2) {
        name =
            '${userName.substring(0, 2)}***@${userName.split('@')[1]}';
      } else {
        name =
            '${userName.substring(0, 1)}***@${userName.split('@')[1]}';
      }
    } else {
      if (userName.length > 7) {
        name =
            '+$countryCode ${userName.substring(0, 3)}***${userName.substring(
              userName.length - 4, userName.length,
            )}';
      } else {
        name =
            '+$countryCode ${userName.substring(0, 2)}***${userName.substring(userName.length - 2, userName.length)}';
      }
    }
    return name;
  }
}
