package com.wxapp.controller;

import com.wxapp.common.ApiResult;
import com.wxapp.dto.MomentActionCountVo;
import com.wxapp.dto.MomentCommentVo;
import com.wxapp.dto.MomentVo;
import com.wxapp.dto.PostMomentRequest;
import com.wxapp.service.MomentService;
import jakarta.validation.Valid;
import java.util.List;
import lombok.Data;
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

  /** 当前用户点赞过的动态（仍可见），用于「喜欢」列表 */
  @GetMapping("/feed/liked")
  public ApiResult<List<MomentVo>> feedLiked() {
    return ApiResult.ok(momentService.feedLiked());
  }

  @GetMapping("/{id}/actions")
  public ApiResult<MomentActionCountVo> actions(@PathVariable Long id) {
    return ApiResult.ok(momentService.counts(id));
  }

  @GetMapping("/{id}/comments")
  public ApiResult<List<MomentCommentVo>> comments(@PathVariable Long id) {
    return ApiResult.ok(momentService.comments(id));
  }

  @PostMapping("/{id}/like")
  public ApiResult<MomentActionCountVo> like(@PathVariable Long id) {
    return ApiResult.ok(momentService.toggleLike(id));
  }

  @PostMapping("/{id}/collect")
  public ApiResult<MomentActionCountVo> collect(@PathVariable Long id) {
    return ApiResult.ok(momentService.toggleCollect(id));
  }

  @PostMapping("/{id}/comments")
  public ApiResult<MomentCommentVo> comment(@PathVariable Long id, @Valid @RequestBody CommentRequest req) {
    return ApiResult.ok(momentService.comment(id, req.getContent(), req.getParentId()));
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

  @Data
  public static class CommentRequest {
    private String content;
    private Long parentId;
  }
}
