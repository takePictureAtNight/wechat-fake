package com.wxapp.controller;

import com.wxapp.common.ApiResult;
import com.wxapp.dto.MomentVo;
import com.wxapp.dto.PostMomentRequest;
import com.wxapp.service.MomentService;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/moments")
@RequiredArgsConstructor
public class MomentController {
  private final MomentService momentService;

  @GetMapping("/feed")
  public ApiResult<List<MomentVo>> feed() {
    return ApiResult.ok(momentService.feed());
  }

  @PostMapping
  public ApiResult<MomentVo> post(@Valid @RequestBody PostMomentRequest req) {
    return ApiResult.ok(momentService.post(req));
  }

  @DeleteMapping("/{id}")
  public ApiResult<Void> delete(@PathVariable Long id) {
    momentService.delete(id);
    return ApiResult.ok();
  }
}
