package com.clubsign.exception;

/** 业务异常：用于把参数校验失败的信息回传到页面 */
public class BizException extends Exception {

    private static final long serialVersionUID = 1L;

    public BizException(String message) {
        super(message);
    }
}
