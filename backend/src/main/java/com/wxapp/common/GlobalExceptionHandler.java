package com.wxapp.common;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice
public class GlobalExceptionHandler {

  @ExceptionHandler(BusinessException.class)
  public ApiResult<Void> handleBiz(BusinessException e) {
    return ApiResult.fail(e.getCode(), e.getMessage());
  }

  @ExceptionHandler(AccessDeniedException.class)
  @ResponseStatus(HttpStatus.FORBIDDEN)
  public ApiResult<Void> handleDenied(AccessDeniedException e) {
    return ApiResult.fail(403, "无权限");
  }

  @ExceptionHandler(MethodArgumentNotValidException.class)
  public ApiResult<Void> handleValid(MethodArgumentNotValidException e) {
    String msg =
        e.getBindingResult().getFieldErrors().stream()
            .findFirst()
            .map(err -> err.getField() + ": " + err.getDefaultMessage())
            .orElse("参数错误");
    return ApiResult.fail(400, msg);
  }

  @ExceptionHandler(Exception.class)
  public ApiResult<Void> handleOther(Exception e) {
    return ApiResult.fail(500, e.getMessage() != null ? e.getMessage() : "服务器错误");
  }
}
