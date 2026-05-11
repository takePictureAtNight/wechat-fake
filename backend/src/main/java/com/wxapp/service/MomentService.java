package com.wxapp.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wxapp.common.BusinessException;
import com.wxapp.common.SecurityUtil;
import com.wxapp.dto.MomentActionCountVo;
import com.wxapp.dto.MomentCommentVo;
import com.wxapp.dto.MomentVo;
import com.wxapp.dto.PostMomentRequest;
import com.wxapp.entity.Moment;
import com.wxapp.entity.MomentCollect;
import com.wxapp.entity.MomentComment;
import com.wxapp.entity.MomentLike;
import com.wxapp.entity.MomentVisibleGroup;
import com.wxapp.entity.SysUser;
import com.wxapp.mapper.MomentCollectMapper;
import com.wxapp.mapper.MomentCommentMapper;
import com.wxapp.mapper.MomentLikeMapper;
import com.wxapp.mapper.MomentMapper;
import com.wxapp.mapper.MomentVisibleGroupMapper;
import com.wxapp.mapper.SysUserMapper;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Objects;
import java.util.stream.Collectors;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

@Service
public class MomentService {
  private static final ObjectMapper JSON = new ObjectMapper();
  private static final int MAX_COMMENT_LENGTH = 500;

  private final MomentMapper momentMapper;
  private final MomentVisibleGroupMapper momentVisibleGroupMapper;
  private final SysUserMapper userMapper;
  private final GroupService groupService;
  private final MomentLikeMapper momentLikeMapper;
  private final MomentCommentMapper momentCommentMapper;
  private final MomentCollectMapper momentCollectMapper;

  public MomentService(
      MomentMapper momentMapper,
      MomentVisibleGroupMapper momentVisibleGroupMapper,
      SysUserMapper userMapper,
      GroupService groupService,
      MomentLikeMapper momentLikeMapper,
      MomentCommentMapper momentCommentMapper,
      MomentCollectMapper momentCollectMapper) {
    this.momentMapper = momentMapper;
    this.momentVisibleGroupMapper = momentVisibleGroupMapper;
    this.userMapper = userMapper;
    this.groupService = groupService;
    this.momentLikeMapper = momentLikeMapper;
    this.momentCommentMapper = momentCommentMapper;
    this.momentCollectMapper = momentCollectMapper;
  }

  @Transactional
  public MomentVo post(PostMomentRequest req) {
    Long me = SecurityUtil.currentUser().getUserId();
    String v = req.getVisibility().toUpperCase();
    if (!List.of("ALL", "SELF", "GROUPS").contains(v)) {
      throw new BusinessException(400, "visibility 无效");
    }
    if ("GROUPS".equals(v)) {
      if (req.getVisibleGroupIds() == null || req.getVisibleGroupIds().isEmpty()) {
        throw new BusinessException(400, "请选择可见群");
      }
      for (Long gid : req.getVisibleGroupIds()) {
        groupService.requireMember(gid, me);
      }
    }
    String content = req.getContent() == null ? "" : req.getContent().trim();
    List<String> imageUrls = normalizeImageUrls(req.getImageUrls());
    if (!StringUtils.hasText(content) && imageUrls.isEmpty()) {
      throw new BusinessException(400, "动态内容和图片不能都为空");
    }
    Moment m = new Moment();
    m.setUserId(me);
    m.setContent(content);
    m.setImageUrls(toJson(imageUrls));
    m.setVisibility(v);
    m.setCreatedAt(LocalDateTime.now());
    momentMapper.insert(m);
    if ("GROUPS".equals(v)) {
      for (Long gid : req.getVisibleGroupIds()) {
        MomentVisibleGroup row = new MomentVisibleGroup();
        row.setMomentId(m.getId());
        row.setGroupId(gid);
        momentVisibleGroupMapper.insert(row);
      }
    }
    return toVo(m, me);
  }

  public List<MomentVo> feed() {
    Long me = SecurityUtil.currentUser().getUserId();
    List<Moment> list = momentMapper.listVisibleForUser(me);
    return list.stream().map(m -> toVo(m, me)).collect(Collectors.toList());
  }

  /** 我点过赞的动态（仍可见），按点赞时间倒序。 */
  public List<MomentVo> feedLiked() {
    Long me = SecurityUtil.currentUser().getUserId();
    List<Moment> list = momentMapper.listLikedVisibleForUser(me);
    return list.stream().map(m -> toVo(m, me)).collect(Collectors.toList());
  }

  public MomentActionCountVo counts(Long momentId) {
    Long me = SecurityUtil.currentUser().getUserId();
    requireAccessibleMoment(momentId, me);
    MomentActionCountVo vo = new MomentActionCountVo();
    vo.setMomentId(momentId);
    vo.setLikeCount(momentLikeMapper.selectCount(Wrappers.lambdaQuery(MomentLike.class).eq(MomentLike::getMomentId, momentId)));
    vo.setCommentCount(momentCommentMapper.selectCount(Wrappers.lambdaQuery(MomentComment.class).eq(MomentComment::getMomentId, momentId)));
    vo.setCollectCount(momentCollectMapper.selectCount(Wrappers.lambdaQuery(MomentCollect.class).eq(MomentCollect::getMomentId, momentId)));
    vo.setLikedByMe(momentLikeMapper.selectCount(Wrappers.lambdaQuery(MomentLike.class).eq(MomentLike::getMomentId, momentId).eq(MomentLike::getUserId, me)) > 0);
    vo.setCollectedByMe(momentCollectMapper.selectCount(Wrappers.lambdaQuery(MomentCollect.class).eq(MomentCollect::getMomentId, momentId).eq(MomentCollect::getUserId, me)) > 0);
    return vo;
  }

  @Transactional
  public MomentActionCountVo toggleLike(Long momentId) {
    Long me = SecurityUtil.currentUser().getUserId();
    requireAccessibleMoment(momentId, me);
    var q = Wrappers.lambdaQuery(MomentLike.class).eq(MomentLike::getMomentId, momentId).eq(MomentLike::getUserId, me);
    MomentLike exists = momentLikeMapper.selectOne(q);
    if (exists != null) {
      momentLikeMapper.deleteById(exists.getId());
    } else {
      MomentLike row = new MomentLike();
      row.setMomentId(momentId);
      row.setUserId(me);
      row.setCreatedAt(LocalDateTime.now());
      try {
        momentLikeMapper.insert(row);
      } catch (DataIntegrityViolationException ignored) {
        // 并发下唯一键冲突：视为已点赞，与最终 counts 一致即可
      }
    }
    return counts(momentId);
  }

  @Transactional
  public MomentActionCountVo toggleCollect(Long momentId) {
    Long me = SecurityUtil.currentUser().getUserId();
    requireAccessibleMoment(momentId, me);
    var q = Wrappers.lambdaQuery(MomentCollect.class).eq(MomentCollect::getMomentId, momentId).eq(MomentCollect::getUserId, me);
    MomentCollect exists = momentCollectMapper.selectOne(q);
    if (exists != null) {
      momentCollectMapper.deleteById(exists.getId());
    } else {
      MomentCollect row = new MomentCollect();
      row.setMomentId(momentId);
      row.setUserId(me);
      row.setCreatedAt(LocalDateTime.now());
      try {
        momentCollectMapper.insert(row);
      } catch (DataIntegrityViolationException ignored) {
        // 并发唯一键冲突：视为已收藏
      }
    }
    return counts(momentId);
  }

  @Transactional
  public MomentCommentVo comment(Long momentId, String content, Long parentId) {
    Long me = SecurityUtil.currentUser().getUserId();
    requireAccessibleMoment(momentId, me);
    String text = content == null ? "" : content.trim();
    if (!StringUtils.hasText(text)) {
      throw new BusinessException(400, "评论内容不能为空");
    }
    if (text.length() > MAX_COMMENT_LENGTH) {
      throw new BusinessException(400, "评论最多 " + MAX_COMMENT_LENGTH + " 字");
    }
    if (parentId != null) {
      MomentComment parent = momentCommentMapper.selectById(parentId);
      if (parent == null || !Objects.equals(parent.getMomentId(), momentId)) {
        throw new BusinessException(400, "回复的评论不存在");
      }
      if (parent.getParentId() != null) {
        throw new BusinessException(400, "暂只支持回复一级评论");
      }
    }
    MomentComment row = new MomentComment();
    row.setMomentId(momentId);
    row.setUserId(me);
    row.setParentId(parentId);
    row.setContent(text);
    row.setCreatedAt(LocalDateTime.now());
    momentCommentMapper.insert(row);
    return toCommentVo(row);
  }

  public List<MomentCommentVo> comments(Long momentId) {
    Long me = SecurityUtil.currentUser().getUserId();
    requireAccessibleMoment(momentId, me);
    List<MomentComment> list = momentCommentMapper.selectList(
        Wrappers.lambdaQuery(MomentComment.class).eq(MomentComment::getMomentId, momentId).orderByAsc(MomentComment::getCreatedAt));
    return list.stream().map(this::toCommentVo).collect(Collectors.toList());
  }

  @Transactional
  public void delete(Long momentId) {
    Long me = SecurityUtil.currentUser().getUserId();
    Moment m = momentMapper.selectById(momentId);
    if (m == null) {
      throw new BusinessException(404, "动态不存在");
    }
    if (!m.getUserId().equals(me)) {
      throw new BusinessException(403, "只能删除自己的动态");
    }
    momentMapper.deleteById(momentId);
  }

  private Moment requireMoment(Long id) {
    Moment m = momentMapper.selectById(id);
    if (m == null) throw new BusinessException(404, "动态不存在");
    return m;
  }

  /** 与动态列表可见范围一致，用于点赞/收藏/评论/计数等接口防越权。 */
  private void requireAccessibleMoment(Long momentId, Long viewer) {
    if (momentMapper.countVisibleToUser(momentId, viewer) < 1) {
      throw new BusinessException(404, "动态不存在或无权限");
    }
  }

  private MomentVo toVo(Moment m, Long viewer) {
    MomentVo vo = new MomentVo();
    vo.setId(m.getId());
    vo.setUserId(m.getUserId());
    vo.setContent(m.getContent());
    vo.setImageUrls(parseImageUrls(m.getImageUrls()));
    vo.setCreatedAt(m.getCreatedAt());
    SysUser author = userMapper.selectById(m.getUserId());
    vo.setAuthorNickname(author != null ? author.getNickname() : "");
    vo.setAuthorAvatarUrl(author != null ? author.getAvatarUrl() : null);
    boolean isAuthor = viewer != null && viewer.equals(m.getUserId());
    if (isAuthor) {
      vo.setVisibility(m.getVisibility());
      if ("GROUPS".equals(m.getVisibility())) {
        List<MomentVisibleGroup> rows = momentVisibleGroupMapper.selectList(
            Wrappers.lambdaQuery(MomentVisibleGroup.class).eq(MomentVisibleGroup::getMomentId, m.getId()));
        vo.setVisibleGroupIds(rows.stream().map(MomentVisibleGroup::getGroupId).collect(Collectors.toList()));
      } else {
        vo.setVisibleGroupIds(List.of());
      }
    } else {
      vo.setVisibility(null);
      vo.setVisibleGroupIds(null);
    }
    return vo;
  }

  private MomentCommentVo toCommentVo(MomentComment c) {
    MomentCommentVo vo = new MomentCommentVo();
    vo.setId(c.getId());
    vo.setMomentId(c.getMomentId());
    vo.setUserId(c.getUserId());
    vo.setParentId(c.getParentId());
    vo.setContent(c.getContent());
    vo.setCreatedAt(c.getCreatedAt());
    SysUser u = userMapper.selectById(c.getUserId());
    vo.setNickname(u != null ? u.getNickname() : "");
    vo.setAvatarUrl(u != null ? u.getAvatarUrl() : null);
    return vo;
  }

  private List<String> normalizeImageUrls(List<String> input) {
    if (input == null || input.isEmpty()) return List.of();
    List<String> out = new ArrayList<>();
    for (String u : input) {
      if (!StringUtils.hasText(u)) continue;
      out.add(u.trim());
      if (out.size() >= 9) break;
    }
    return out;
  }

  private String toJson(List<String> list) {
    try {
      return JSON.writeValueAsString(list == null ? List.of() : list);
    } catch (Exception e) {
      throw new BusinessException(500, "动态图片保存失败");
    }
  }

  private List<String> parseImageUrls(String raw) {
    if (!StringUtils.hasText(raw)) return List.of();
    try {
      return JSON.readValue(raw, new TypeReference<List<String>>() {});
    } catch (Exception e) {
      return List.of();
    }
  }
}
