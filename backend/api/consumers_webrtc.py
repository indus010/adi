"""
WebRTC signaling consumer for video/audio calls.
Handles WebSocket connections for WebRTC peer-to-peer signaling.
"""
import json
import logging
import time
from typing import Any, Dict

from channels.generic.websocket import AsyncWebsocketConsumer
from channels.db import database_sync_to_async
from django.contrib.auth.models import User
from .models import Call

logger = logging.getLogger(__name__)


class WebRTCConsumer(AsyncWebsocketConsumer):
    """WebSocket consumer for WebRTC signaling (offer/answer/ICE candidates)."""

    # Class-level storage for missed messages (message replay)
    # Format: {call_id: [list of messages]}
    _call_messages: Dict[str, list] = {}

    def __init__(self, *args: Any, **kwargs: Any) -> None:
        super().__init__(*args, **kwargs)
        self.call_id: str = ""
        self.room_group_name: str = ""
        self.user: Any = None

    async def connect(self) -> None:
        """Handle WebSocket connection for WebRTC signaling."""
        url_route = self.scope.get("url_route", {})
        kwargs = url_route.get("kwargs", {})
        self.call_id = str(kwargs.get("call_id", ""))
        self.room_group_name = f"webrtc_call_{self.call_id}"
        self.user = self.scope["user"]

        logger.info(
            "WebRTC CONNECT attempt: call_id=%s, user=%s",
            self.call_id,
            self.user.username if self.user.is_authenticated else "anonymous",
        )

        # Check if user is authenticated
        if not self.user.is_authenticated:
            logger.warning("WebRTC CONNECT rejected: user not authenticated (call_id=%s)", self.call_id)
            await self.close()
            return

        # Verify user has access to this call
        has_access = await self.check_call_access(self.user, self.call_id)
        if not has_access:
            logger.warning("WebRTC CONNECT rejected: no access to call %s for user %s", self.call_id, self.user.username)
            await self.close()
            return

        # Join room group
        await self.channel_layer.group_add(
            self.room_group_name,
            self.channel_name
        )

        await self.accept()
        logger.info("WebRTC CONNECT success: Joined group %s (user=%s)", self.room_group_name, self.user.username)
        
        # Send any missed messages to newly connected client (message replay)
        # IMPORTANT: Only replay messages from OTHER users (not from current user)
        # This ensures both parties get offers/answers/ICE candidates when they connect
        if self.call_id in WebRTCConsumer._call_messages:
            replayed_count = 0
            for msg in WebRTCConsumer._call_messages[self.call_id]:
                # Don't replay call-ended messages (which should be fresh)
                if msg.get('type') == 'call-ended':
                    continue
                
                # Don't replay messages from the current user (same as broadcast behavior)
                if msg.get('from_user_id') == self.user.id:
                    continue
                
                # Replay message from other users
                await self.send(text_data=json.dumps(msg))
                replayed_count += 1
                logger.info(
                    "Replayed message to user %s: type=%s, from_user_id=%s (call_id=%s)",
                    self.user.username,
                    msg.get('type'),
                    msg.get('from_user_id'),
                    self.call_id
                )
            if replayed_count > 0:
                logger.info(
                    "Replayed %d missed message(s) to user %s (call_id=%s)",
                    replayed_count,
                    self.user.username,
                    self.call_id
                )

    async def disconnect(self, close_code: int) -> None:
        """Handle WebSocket disconnection."""
        await self.channel_layer.group_discard(
            self.room_group_name,
            self.channel_name
        )
        logger.info("WebRTC DISCONNECT: Left group %s (close_code=%s)", self.room_group_name, close_code)
        
        # Clean up old messages for this call (optional - prevents memory leaks)
        # Keep messages for 5 minutes after last disconnect
        # This is a simple cleanup - in production, consider using Redis with TTL
        if self.call_id in WebRTCConsumer._call_messages:
            # For now, we keep messages until call ends
            # In production, add timestamp-based cleanup here
            pass

    async def receive(self, text_data: str) -> None:
        """Handle WebRTC signaling messages (offer, answer, ICE candidates)."""
        try:
            data = json.loads(text_data)
            message_type = data.get("type")

            logger.info("WebRTC RECEIVE: call_id=%s, type=%s, user=%s", self.call_id, message_type, self.user.username)

            # Route message based on type
            if message_type == "offer":
                await self.handle_offer(data)
            elif message_type == "answer":
                await self.handle_answer(data)
            elif message_type == "ice-candidate":
                await self.handle_ice_candidate(data)
            elif message_type == "call-ended":
                await self.handle_call_ended()
            elif message_type == "media-connected":
                await self.handle_media_connected()
            elif message_type == "call-failed":
                await self.handle_call_failed()
            else:
                logger.warning("Unknown WebRTC message type: %s", message_type)
                await self.send(text_data=json.dumps({
                    "error": f"Unknown message type: {message_type}"
                }))

        except json.JSONDecodeError as e:
            logger.error("Invalid JSON in WebRTC message: %s", e)
            await self.send(text_data=json.dumps({
                "error": "Invalid message format"
            }))
        except Exception as e:
            logger.error("Error processing WebRTC message: %s", e, exc_info=True)
            await self.send(text_data=json.dumps({
                "error": f"Failed to process message: {str(e)}"
            }))

    async def handle_offer(self, data: Dict[str, Any]) -> None:
        """Handle WebRTC offer from caller."""
        offer = data.get("offer")
        if not offer:
            await self.send(text_data=json.dumps({"error": "Missing offer"}))
            return

        # Store the offer for message replay
        if self.call_id not in WebRTCConsumer._call_messages:
            WebRTCConsumer._call_messages[self.call_id] = []
        
        # Remove any previous offer for this call (only keep latest)
        WebRTCConsumer._call_messages[self.call_id] = [
            m for m in WebRTCConsumer._call_messages[self.call_id] 
            if m.get('type') != 'offer'
        ]
        
        # Store the new offer
        offer_msg = {
            "type": "offer",
            "offer": offer,
            "from_user_id": self.user.id,
            "from_username": self.user.username,
        }
        WebRTCConsumer._call_messages[self.call_id].append(offer_msg)

        # Broadcast offer to other participants
        logger.info(
            "Broadcasting offer to group %s from user %s (call_id=%s)",
            self.room_group_name,
            self.user.username,
            self.call_id
        )
        await self.channel_layer.group_send(
            self.room_group_name,
            {
                "type": "webrtc_offer",
                "offer": offer,
                "from_user_id": self.user.id,
                "from_username": self.user.username,
            }
        )

    async def handle_answer(self, data: Dict[str, Any]) -> None:
        """Handle WebRTC answer from callee."""
        answer = data.get("answer")
        if not answer:
            await self.send(text_data=json.dumps({"error": "Missing answer"}))
            return

        # Store the answer for message replay
        if self.call_id not in WebRTCConsumer._call_messages:
            WebRTCConsumer._call_messages[self.call_id] = []
        
        # Remove any previous answer for this call (only keep latest)
        WebRTCConsumer._call_messages[self.call_id] = [
            m for m in WebRTCConsumer._call_messages[self.call_id] 
            if m.get('type') != 'answer'
        ]
        
        # Store the new answer
        answer_msg = {
            "type": "answer",
            "answer": answer,
            "from_user_id": self.user.id,
            "from_username": self.user.username,
        }
        WebRTCConsumer._call_messages[self.call_id].append(answer_msg)

        # Broadcast answer to other participants
        logger.info(
            "Broadcasting answer to group %s from user %s (call_id=%s)",
            self.room_group_name,
            self.user.username,
            self.call_id
        )
        await self.channel_layer.group_send(
            self.room_group_name,
            {
                "type": "webrtc_answer",
                "answer": answer,
                "from_user_id": self.user.id,
                "from_username": self.user.username,
            }
        )

    async def handle_ice_candidate(self, data: Dict[str, Any]) -> None:
        """Handle ICE candidate from peer."""
        candidate = data.get("candidate")
        if not candidate:
            await self.send(text_data=json.dumps({"error": "Missing candidate"}))
            return

        # Store ICE candidate for message replay (limit to last 10 per call to avoid memory issues)
        if self.call_id not in WebRTCConsumer._call_messages:
            WebRTCConsumer._call_messages[self.call_id] = []
        
        # Get all non-ICE messages and ICE candidates
        non_ice_messages = [m for m in WebRTCConsumer._call_messages[self.call_id] if m.get('type') != 'ice-candidate']
        ice_candidates = [m for m in WebRTCConsumer._call_messages[self.call_id] if m.get('type') == 'ice-candidate']
        
        # Add new ICE candidate
        ice_candidates.append({
            "type": "ice-candidate",
            "candidate": candidate,
            "from_user_id": self.user.id,
            "from_username": self.user.username,
        })
        
        # Keep only last 10 ICE candidates per call
        if len(ice_candidates) > 10:
            ice_candidates = ice_candidates[-10:]
        
        # Update stored messages
        WebRTCConsumer._call_messages[self.call_id] = non_ice_messages + ice_candidates

        # Broadcast ICE candidate to other participants
        await self.channel_layer.group_send(
            self.room_group_name,
            {
                "type": "webrtc_ice_candidate",
                "candidate": candidate,
                "from_user_id": self.user.id,
                "from_username": self.user.username,
            }
        )

    async def handle_call_ended(self) -> None:
        """Handle call end notification."""
        # Deduplication: Check if we already processed this call-ended for this user
        # Use a simple in-memory set to track recent call-ended messages
        # Format: (call_id, user_id) -> timestamp
        if not hasattr(WebRTCConsumer, '_recent_call_ended'):
            WebRTCConsumer._recent_call_ended = {}
        
        call_ended_key = (self.call_id, self.user.id)
        current_time = time.time()
        
        # Check if we received this call-ended recently (within last 5 seconds)
        if call_ended_key in WebRTCConsumer._recent_call_ended:
            last_time = WebRTCConsumer._recent_call_ended[call_ended_key]
            if current_time - last_time < 5.0:
                logger.debug(
                    "Duplicate call-ended message ignored: call_id=%s, user=%s (received %d seconds ago)",
                    self.call_id,
                    self.user.username,
                    int(current_time - last_time)
                )
                return
        
        # Record this call-ended message
        WebRTCConsumer._recent_call_ended[call_ended_key] = current_time
        
        # Clean up old entries (older than 10 seconds)
        WebRTCConsumer._recent_call_ended = {
            k: v for k, v in WebRTCConsumer._recent_call_ended.items()
            if current_time - v < 10.0
        }
        
        logger.info(
            "Call ended by user %s (call_id=%s)",
            self.user.username,
            self.call_id
        )
        
        # Clean up stored messages for this call
        if self.call_id in WebRTCConsumer._call_messages:
            del WebRTCConsumer._call_messages[self.call_id]
            logger.info("Cleaned up stored messages for call %s", self.call_id)
        
        # Broadcast call ended to all participants
        await self.channel_layer.group_send(
            self.room_group_name,
            {
                "type": "webrtc_call_ended",
                "from_user_id": self.user.id,
                "from_username": self.user.username,
            }
        )

    async def webrtc_offer(self, event: Dict[str, Any]) -> None:
        """Send WebRTC offer to WebSocket."""
        # Don't send back to sender
        if event["from_user_id"] == self.user.id:
            logger.debug(
                "Skipping offer replay to sender: user %s (call_id=%s)",
                self.user.username,
                self.call_id
            )
            return

        logger.info(
            "Sending offer to user %s from user_id %s (call_id=%s)",
            self.user.username,
            event["from_user_id"],
            self.call_id
        )
        await self.send(text_data=json.dumps({
            "type": "offer",
            "offer": event["offer"],
            "from_user_id": event["from_user_id"],
            "from_username": event["from_username"],
        }))

    async def webrtc_answer(self, event: Dict[str, Any]) -> None:
        """Send WebRTC answer to WebSocket."""
        # Don't send back to sender
        if event["from_user_id"] == self.user.id:
            logger.debug(
                "Skipping answer replay to sender: user %s (call_id=%s)",
                self.user.username,
                self.call_id
            )
            return

        logger.info(
            "Sending answer to user %s from user_id %s (call_id=%s)",
            self.user.username,
            event["from_user_id"],
            self.call_id
        )
        await self.send(text_data=json.dumps({
            "type": "answer",
            "answer": event["answer"],
            "from_user_id": event["from_user_id"],
            "from_username": event["from_username"],
        }))

    async def webrtc_ice_candidate(self, event: Dict[str, Any]) -> None:
        """Send ICE candidate to WebSocket."""
        # Don't send back to sender
        if event["from_user_id"] == self.user.id:
            return

        await self.send(text_data=json.dumps({
            "type": "ice-candidate",
            "candidate": event["candidate"],
            "from_user_id": event["from_user_id"],
            "from_username": event["from_username"],
        }))

    async def webrtc_call_ended(self, event: Dict[str, Any]) -> None:
        """Send call ended notification to WebSocket."""
        await self.send(text_data=json.dumps({
            "type": "call-ended",
            "from_user_id": event["from_user_id"],
            "from_username": event["from_username"],
        }))

    async def handle_media_connected(self) -> None:
        """Handle media connected event - start billing timer."""
        logger.info(
            "Media connected for call %s by user %s",
            self.call_id,
            self.user.username
        )
        
        # Update call to mark media as connected and set started_at
        await self.update_call_media_connected()
    
    async def handle_call_failed(self) -> None:
        """Handle call failed event - cancel call if media couldn't be established."""
        logger.warning(
            "Call failed (media not established) for call %s by user %s",
            self.call_id,
            self.user.username
        )
        
        # Cancel the call if media failed
        await self.cancel_call_on_media_failure()
    
    @database_sync_to_async
    def update_call_media_connected(self) -> None:
        """Update call to mark media as connected and start billing timer."""
        try:
            call = Call.objects.get(id=self.call_id)
            
            # Only set started_at if not already set (first media connection)
            if not call.media_connected:
                from django.utils import timezone
                call.media_connected = True
                if not call.started_at:
                    call.started_at = timezone.now()
                    logger.info(
                        "Call %s: Media connected, started_at set to %s (billing timer started)",
                        call.id,
                        call.started_at
                    )
                else:
                    logger.info(
                        "Call %s: Media connected (started_at already set to %s)",
                        call.id,
                        call.started_at
                    )
                call.save(update_fields=['media_connected', 'started_at', 'updated_at'])
            else:
                logger.debug("Call %s: Media already marked as connected", call.id)
        except Call.DoesNotExist:
            logger.error("Call %s not found when updating media_connected", self.call_id)
        except Exception as e:
            logger.error("Error updating call media_connected: %s", e, exc_info=True)
    
    @database_sync_to_async
    def cancel_call_on_media_failure(self) -> None:
        """Cancel call if media failed to establish."""
        try:
            call = Call.objects.get(id=self.call_id)
            
            # Only cancel if call is still active and media never connected
            if call.status == Call.STATUS_ACTIVE and not call.media_connected:
                call.status = Call.STATUS_CANCELLED
                # Don't set started_at if media never connected
                call.save(update_fields=['status', 'updated_at'])
                logger.info(
                    "Call %s cancelled due to media failure (no billing)",
                    call.id
                )
            else:
                logger.debug(
                    "Call %s: Not cancelling - status=%s, media_connected=%s",
                    call.id,
                    call.status,
                    call.media_connected
                )
        except Call.DoesNotExist:
            logger.error("Call %s not found when cancelling on media failure", self.call_id)
        except Exception as e:
            logger.error("Error cancelling call on media failure: %s", e, exc_info=True)

    @database_sync_to_async
    def check_call_access(self, user: User, call_id: str) -> bool:
        """Check if user has access to this call."""
        try:
            # Include doctor in select_related
            call = Call.objects.select_related('user', 'counsellor', 'doctor').get(id=call_id)
            
            # User who created the call can always access
            if call.user == user:
                return True
            
            # Counsellor can access if:
            # 1. They are assigned to the call (counsellor is set), OR
            # 2. They are a counsellor and the call is in ringing/scheduled status (not yet assigned)
            #    AND not assigned to a doctor (to avoid crossing lanes)
            if hasattr(user, 'counsellorprofile'):
                if call.counsellor == user:
                    return True
                # Allow counsellors to connect to queued calls (ringing/scheduled status)
                # Ensure it's not already assigned to a doctor
                if call.counsellor is None and call.doctor is None and call.status in [Call.STATUS_RINGING, Call.STATUS_SCHEDULED]:
                    return True
                    
            # Doctor access
            if hasattr(user, 'doctorprofile'):
                if call.doctor == user:
                    return True
                # Allow doctors to connect to queued calls (ringing/scheduled status)
                # Ensure it's not already assigned to a counsellor
                if call.doctor is None and call.counsellor is None and call.status in [Call.STATUS_RINGING, Call.STATUS_SCHEDULED]:
                    return True
            
            return False
        except Call.DoesNotExist:
            logger.error("Call %s not found", call_id)
            return False
        except Exception as e:
            logger.error("Error checking call access: %s", e, exc_info=True)
            return False

