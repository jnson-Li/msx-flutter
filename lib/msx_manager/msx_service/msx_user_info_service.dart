

import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

abstract class MSXIUserInfoService{
    //定义用户信息
    MSXUserInfoModel? getUserInfo();

    //判断用户是否已登录
    bool isLogin();

    //强制接口请求获取用户信息
    Future<MSXUserInfoModel?> getUserInfoFromApi({String? token});

    void saveUserInfoCache({required MSXUserInfoModel userInfo});

    MSXUserInfoModel? getCachedUserInfo();

    void updateUserInfo({MSXUserInfoModel? userInfo});

    Future clearUserInfo();
}