"""Chat-related views."""
import logging
from datetime import timedelta
from typing import Any

from django.utils import timezone
from rest_framework import generics, permissions, status
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

from ..models import Chat, ChatMessage
from ..serializers import (
    ChatCreateSerializer,
    ChatMessageCreateSerializer,
    ChatMessageSerializer,
    ChatSerializer,
)

logger = logging.getLogger(__name__)


class ChatCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request: Request) -> Response:
        # Check wallet balance before allowing chat creation
        from ..utils.billing import check_chat_wallet_balance
        
        has_balance, message, current_balance = check_chat_wallet_balance(request.user)
        if not has_balance:
            return Response(
                {
                    "error": message,
                    "wallet_minutes": current_balance,
                    "required_minimum": 50,  # Minimum ₹50 balance required to start chat
                },
                status=status.HTTP_400_BAD_REQUEST
            )
        
        serializer = ChatCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        chat = Chat.objects.create(
            user=request.user,
            status="queued",
            initial_message=serializer.validated_data.get("initial_message", ""),
        )

        logger.info(
            f"Chat {chat.id} created by user {request.user.username} "
            f"(wallet balance: {current_balance} minutes)"
        )
        
        # Send push notification to all available counsellors and doctors about new queued chat
        try:
            from api.utils.push_notifications import send_chat_assigned_notification
            from api.utils.availability import get_available_counsellors
            from django.contrib.auth import get_user_model
            User = get_user_model()
            # Get all available counsellors based on their availability schedule
            available_counsellors = get_available_counsellors()
            for counsellor in available_counsellors:
                send_chat_assigned_notification(
                    counsellor=counsellor,
                    user_name=request.user.username,
                    chat_id=chat.id,
                    initial_message=chat.initial_message or ""
                )
            # Get all active doctors
            active_doctors = User.objects.filter(
                doctorprofile__isnull=False,
                is_active=True
            )
            for doctor in active_doctors:
                send_chat_assigned_notification(
                    counsellor=doctor,  # Reuse same function
                    user_name=request.user.username,
                    chat_id=chat.id,
                    initial_message=chat.initial_message or ""
                )
        except Exception as e:
            logger.warning(f"Failed to send push notification for new chat: {e}")

        return Response(
            ChatSerializer(chat).data,
            status=status.HTTP_201_CREATED,
        )


class ChatListView(generics.ListAPIView):
    serializer_class = ChatSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        # Check if user is a counselor or doctor
        is_counselor = hasattr(self.request.user, 'counsellorprofile')
        is_doctor = hasattr(self.request.user, 'doctorprofile')
        
        logger.debug(
            f"ChatListView: User {self.request.user.username} (ID: {self.request.user.id}) requesting chats. "
            f"Is counselor: {is_counselor}, Is doctor: {is_doctor}"
        )
        
        try:
            if is_counselor:
                # For counselors: return ALL chats where they are assigned as counselor
                # This includes queued, active, inactive, completed, and cancelled chats
                counselor_id = self.request.user.id
                
                queryset = Chat.objects.filter(
                    counsellor_id=counselor_id
                ).select_related('user', 'counsellor', 'doctor').prefetch_related('messages').order_by("-created_at", "-updated_at")
                
                count = queryset.count()
                logger.debug(
                    f"ChatListView: Counselor {self.request.user.username} (ID: {counselor_id}) requesting chats. "
                    f"Query: counsellor_id={counselor_id}, Found {count} chats"
                )
                
                # Log status breakdown for debugging
                status_counts = {}
                for chat in queryset:
                    status = chat.status
                    status_counts[status] = status_counts.get(status, 0) + 1
                logger.debug(
                    f"ChatListView: Status breakdown for counselor {counselor_id}: {status_counts}"
                )
                
                if count > 0:
                    logger.debug(f"ChatListView: Showing {min(count, 10)} chats to counselor:")
                    for chat in queryset[:10]:
                        msg_count = chat.messages.count() if hasattr(chat, 'messages') else ChatMessage.objects.filter(chat=chat).count()
                        logger.debug(
                            f"  - Chat ID: {chat.id}, User: {chat.user.username} (ID: {chat.user.id}), "
                            f"Status: {chat.status}, Counsellor ID: {chat.counsellor_id}, "
                            f"Messages: {msg_count}, Created: {chat.created_at}, Ended: {chat.ended_at}"
                        )
                
                return queryset
            elif is_doctor:
                # For doctors: return ALL chats where they are assigned as doctor
                doctor_id = self.request.user.id
                
                queryset = Chat.objects.filter(
                    doctor_id=doctor_id
                ).select_related('user', 'counsellor', 'doctor').prefetch_related('messages').order_by("-created_at", "-updated_at")
                
                count = queryset.count()
                logger.debug(
                    f"ChatListView: Counselor {self.request.user.username} (ID: {counselor_id}) requesting chats. "
                    f"Query: counsellor_id={counselor_id}, Found {count} chats"
                )
                
                if count > 0:
                    logger.debug(f"ChatListView: Showing {min(count, 10)} chats to counselor:")
                    for chat in queryset[:10]:
                        msg_count = chat.messages.count() if hasattr(chat, 'messages') else ChatMessage.objects.filter(chat=chat).count()
                        logger.debug(
                            f"  - Chat ID: {chat.id}, User: {chat.user.username} (ID: {chat.user.id}), "
                            f"Status: {chat.status}, Counsellor ID: {chat.counsellor_id}, "
                            f"Messages: {msg_count}, Created: {chat.created_at}"
                        )
                else:
                    all_chats = Chat.objects.select_related('counsellor').all()[:10]
                    total_chats = Chat.objects.count()
                    chats_with_counselor = Chat.objects.exclude(counsellor__isnull=True).count()
                    
                    logger.warning(
                        f"ChatListView: No chats found for counselor ID {counselor_id}. "
                        f"Total chats in DB: {total_chats}, Chats with counselor: {chats_with_counselor}"
                    )
                    
                    for chat in all_chats:
                        logger.debug(
                            f"  - Chat ID: {chat.id}, User: {chat.user.username}, Status: {chat.status}, "
                            f"Counsellor ID: {chat.counsellor_id}, "
                            f"Counsellor Username: {chat.counsellor.username if chat.counsellor else None}, "
                            f"Created: {chat.created_at}"
                        )
                
                return queryset
            else:
                # For regular users: return only their own chats
                user_id = self.request.user.id
                queryset = Chat.objects.filter(user_id=user_id).select_related('user', 'counsellor').order_by("-created_at", "-updated_at")
                count = queryset.count()
                logger.debug(
                    f"ChatListView: User {self.request.user.username} (ID: {user_id}) requesting chats. "
                    f"Query: user_id={user_id}, Found {count} chats"
                )
                return queryset
        except Exception as e:
            logger.error(
                f"ChatListView: Error getting queryset for user {self.request.user.username} (ID: {self.request.user.id}): {str(e)}",
                exc_info=True
            )
            # Return empty queryset on error to prevent 500 error
            return Chat.objects.none()
    
    def list(self, request, *args, **kwargs):
        """Override list to add better error handling."""
        try:
            return super().list(request, *args, **kwargs)
        except Exception as e:
            logger.error(
                f"ChatListView: Error serializing chats for user {request.user.username} (ID: {request.user.id}): {str(e)}",
                exc_info=True
            )
            from rest_framework.response import Response
            from rest_framework import status
            return Response(
                {"error": "Unable to load chat history. Please try again."},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )


class QueuedChatsView(generics.ListAPIView):
    serializer_class = ChatSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        is_counsellor = hasattr(self.request.user, 'counsellorprofile')
        is_doctor = hasattr(self.request.user, 'doctorprofile')
        
        if not is_counsellor and not is_doctor:
            logger.warning(f"QueuedChatsView: User {self.request.user.username} (ID: {self.request.user.id}) is not a counsellor or doctor")
            return Chat.objects.none()
        
        # Get all queued chats without counselor or doctor assigned
        queryset = Chat.objects.filter(
            status="queued",
            counsellor__isnull=True,
            doctor__isnull=True
        ).select_related('user').order_by("created_at")
        
        count = queryset.count()
        logger.debug(f"QueuedChatsView: Found {count} queued chats for counselor {self.request.user.username} (ID: {self.request.user.id})")
        
        if count > 0:
            for chat in queryset[:5]:
                logger.debug(f"  - Chat ID: {chat.id}, User: {chat.user.username}, Status: {chat.status}, Counsellor: {chat.counsellor}, Created: {chat.created_at}")
        else:
            all_chats = Chat.objects.all()[:10]
            logger.debug(f"QueuedChatsView: No queued chats found. Total chats in DB: {Chat.objects.count()}")
            for chat in all_chats:
                logger.debug(f"  - Chat ID: {chat.id}, User: {chat.user.username}, Status: {chat.status}, Counsellor: {chat.counsellor_id}, Created: {chat.created_at}")
        
        return queryset


class ChatAcceptView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def patch(self, request: Request, chat_id: int) -> Response:
        is_counsellor = hasattr(request.user, 'counsellorprofile')
        is_doctor = hasattr(request.user, 'doctorprofile')
        
        if not is_counsellor and not is_doctor:
            logger.warning(
                f"ChatAcceptView: User {request.user.username} (ID: {request.user.id}) "
                f"is not a counsellor or doctor"
            )
            return Response(
                {"error": "Only counsellors or doctors can accept chats"},
                status=status.HTTP_403_FORBIDDEN
            )

        try:
            chat = Chat.objects.select_related('user', 'counsellor', 'doctor').get(
                id=chat_id, 
                status="queued",
                counsellor__isnull=True,
                doctor__isnull=True
            )
        except Chat.DoesNotExist:
            logger.warning(
                f"ChatAcceptView: Chat {chat_id} not found or not queued. "
                f"User: {request.user.username} (ID: {request.user.id})"
            )
            return Response(
                {"error": "Chat not found or not available"},
                status=status.HTTP_404_NOT_FOUND
            )

        # Assign counselor or doctor to chat and activate it
        provider_type = "counsellor" if is_counsellor else "doctor"
        
        # Check if counsellor is available (warn if not, but allow manual acceptance)
        if is_counsellor:
            from api.utils.availability import is_counsellor_available
            if not is_counsellor_available(request.user):
                logger.warning(
                    f"ChatAcceptView: Counsellor {request.user.username} (ID: {request.user.id}) "
                    f"is accepting chat {chat_id} outside their scheduled availability"
                )
        
        logger.info(
            f"ChatAcceptView: {provider_type.capitalize()} {request.user.username} (ID: {request.user.id}) "
            f"accepting chat {chat_id} from user {chat.user.username} (ID: {chat.user.id})"
        )

        if is_counsellor:
            chat.counsellor = request.user
            chat.doctor = None  # Clear doctor if assigning counsellor
        else:
            chat.doctor = request.user
            chat.counsellor = None  # Clear counsellor if assigning doctor
        
        chat.status = "active"
        chat.started_at = timezone.now()
        chat.save(update_fields=['counsellor', 'doctor', 'status', 'started_at', 'updated_at'])

        # Verify the save
        updated_chat = Chat.objects.get(id=chat_id)
        logger.info(
            f"ChatAcceptView: Chat {chat_id} updated successfully. "
            f"Counsellor ID: {updated_chat.counsellor_id}, Doctor ID: {updated_chat.doctor_id}, Status: {updated_chat.status}"
        )
        
        # Send push notification to user that their chat was accepted
        try:
            from api.utils.push_notifications import send_chat_assigned_notification
            send_chat_assigned_notification(
                counsellor=request.user,
                user_name=chat.user.username,
                chat_id=chat_id,
                initial_message=chat.initial_message or ""
            )
            # Also notify user
            from api.utils.push_notifications import send_general_notification
            send_general_notification(
                user=chat.user,
                title="Chat Connected",
                body=f"{request.user.username} is now available to chat",
                notification_type='chat_accepted',
                data={'chat_id': str(chat_id)}
            )
        except Exception as e:
            logger.warning(f"Failed to send push notification for chat acceptance: {e}")

        return Response(ChatSerializer(updated_chat).data)


class ChatMessageListView(generics.ListCreateAPIView):
    serializer_class = ChatMessageSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        chat_id = self.kwargs.get('chat_id')
        request_user_id = self.request.user.id
        request_username = self.request.user.username
        
        logger.debug(
            f"ChatMessageListView GET: chat_id={chat_id}, "
            f"request_user={request_username} (id={request_user_id})"
        )
        
        try:
            # Get chat with all related data
            chat = Chat.objects.select_related('user', 'counsellor').prefetch_related('messages').get(id=chat_id)
            
            # Log chat details
            logger.debug(
                f"ChatMessageListView: Chat found - ID: {chat_id}, "
                f"User: {chat.user.username} (ID: {chat.user.id}), "
                f"Counsellor: {chat.counsellor.username if chat.counsellor else None} (ID: {chat.counsellor_id}), "
                f"Status: {chat.status}"
            )
            
            # Check if user has access to this chat
            is_chat_user = chat.user_id == request_user_id
            is_chat_counsellor = chat.counsellor_id is not None and chat.counsellor_id == request_user_id
            
            logger.debug(
                f"ChatMessageListView: Access check - is_chat_user={is_chat_user}, "
                f"is_chat_counsellor={is_chat_counsellor}, "
                f"chat_user_id={chat.user_id}, chat_counsellor_id={chat.counsellor_id}, "
                f"request_user_id={request_user_id}"
            )
            
            if not is_chat_user and not is_chat_counsellor:
                logger.warning(
                    f"ChatMessageListView: Access DENIED for user {request_username} (ID: {request_user_id}) "
                    f"to chat {chat_id}. User is not the chat user or assigned counselor."
                )
                return ChatMessage.objects.none()
            
            # IMPORTANT: Only user interaction should activate/reactivate chats
            # When user opens the chat, update last_user_activity and check for inactivity
            if is_chat_user:
                now = timezone.now()
                chat.last_user_activity = now
                
                # Check if chat is active but user has been inactive for > 1 hour
                # Auto-disconnect inactive chats
                if chat.status == 'active' and chat.last_user_activity:
                    one_hour_ago = now - timedelta(hours=1)
                    if chat.last_user_activity < one_hour_ago:
                        # User was inactive for > 1 hour, auto-disconnect
                        logger.info(
                            f"ChatMessageListView GET: Auto-disconnecting inactive chat {chat_id}, "
                            f"last_user_activity={chat.last_user_activity}, "
                            f"hours_inactive={(now - chat.last_user_activity).total_seconds() / 3600:.2f}"
                        )
                        chat.status = 'completed'
                        if not chat.ended_at:
                            chat.ended_at = now
                        # Ensure started_at is set if not already set (for billing)
                        if not chat.started_at:
                            chat.started_at = chat.created_at or now
                        chat.save(update_fields=['status', 'ended_at', 'started_at', 'last_user_activity', 'updated_at'])
                        logger.info(f"Chat {chat_id} auto-disconnected due to 1 hour inactivity")
                    else:
                        # User is active, just update last_user_activity
                        chat.save(update_fields=['last_user_activity', 'updated_at'])
                elif chat.status in ['completed', 'cancelled']:
                    # User is opening a completed/cancelled chat - allow reopening
                    chat.save(update_fields=['last_user_activity', 'updated_at'])
                else:
                    # Chat is queued or active, just update last_user_activity
                    chat.save(update_fields=['last_user_activity', 'updated_at'])
            
            # User has access - return ALL messages for this chat from database
            messages = ChatMessage.objects.filter(
                chat_id=chat_id
            ).select_related('sender', 'chat').order_by("created_at", "id")
            
            msg_count = messages.count()
            
            logger.debug(
                f"ChatMessageListView: Access GRANTED. Returning {msg_count} messages for chat {chat_id}. "
                f"User {request_username} has access."
            )
            
            # Log first few messages for debugging
            if msg_count > 0:
                logger.debug(f"ChatMessageListView: First {min(msg_count, 5)} messages:")
                for msg in messages[:5]:
                    logger.debug(
                        f"  - Message ID: {msg.id}, Sender: {msg.sender.username} (ID: {msg.sender_id}), "
                        f"Text: {msg.text[:50]}..., Created: {msg.created_at}"
                    )
            else:
                logger.debug(
                    f"ChatMessageListView: No messages found in database for chat {chat_id}. "
                    f"Chat exists but has no messages."
                )
            
            return messages
        except Chat.DoesNotExist:
            logger.error(
                f"ChatMessageListView: Chat {chat_id} NOT FOUND in database. "
                f"User: {request_username} (ID: {request_user_id})"
            )
            return ChatMessage.objects.none()
        except Exception as e:
            logger.error(
                f"ChatMessageListView: ERROR getting messages for chat {chat_id}: {e}", 
                exc_info=True
            )
            return ChatMessage.objects.none()

    def post(self, request: Request, chat_id: int) -> Response:
        try:
            chat = Chat.objects.select_related('user', 'counsellor').get(id=chat_id)
        except Chat.DoesNotExist:
            logger.error(f"ChatMessageListView POST: Chat {chat_id} not found")
            return Response(
                {"error": "Chat not found"},
                status=status.HTTP_404_NOT_FOUND
            )

        # Log access check
        logger.info(
            f"ChatMessageListView POST: chat_id={chat_id}, "
            f"request_user={request.user.username} (id={request.user.id}), "
            f"chat_user={chat.user.username} (id={chat.user.id}), "
            f"chat_counsellor={chat.counsellor.username if chat.counsellor else None} "
            f"(id={chat.counsellor_id if chat.counsellor else None}), "
            f"chat_status={chat.status}"
        )

        # Check if user has access to this chat
        is_chat_user = chat.user == request.user
        is_chat_counsellor = chat.counsellor is not None and chat.counsellor == request.user
        
        if not is_chat_user and not is_chat_counsellor:
            logger.warning(
                f"ChatMessageListView POST: Access denied for user {request.user.username} (ID: {request.user.id}) "
                f"to chat {chat_id}"
            )
            return Response(
                {"error": "You don't have access to this chat"},
                status=status.HTTP_403_FORBIDDEN
            )

        # IMPORTANT: Only user can reactivate chats, not counselor
        # If user is sending a message to a completed/cancelled chat, reopen it
        if is_chat_user and chat.status in ['completed', 'cancelled']:
            # User wants to continue the conversation - always allow reopening
            logger.info(
                f"ChatMessageListView POST: User {request.user.username} reopening chat {chat_id} "
                f"(old_status={chat.status}, ended_at={chat.ended_at})"
            )
            chat.reopen()
            # Update last_user_activity
            chat.last_user_activity = timezone.now()
            chat.save(update_fields=['status', 'ended_at', 'last_user_activity', 'updated_at'])
            
            # Notify counselor that user wants to continue chat
            # This will be handled via WebSocket in the consumer
        
        # Check if chat is active (after potential reopen)
        if chat.status != "active":
            logger.warning(
                f"ChatMessageListView POST: Chat {chat_id} is not active (status: {chat.status})"
            )
            return Response(
                {"error": "Chat is not active"},
                status=status.HTTP_400_BAD_REQUEST
            )

        serializer = ChatMessageCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        text = serializer.validated_data["text"]
        logger.info(f"API SAVING MESSAGE: chat_id={chat_id}, sender={request.user.username} (id={request.user.id}), text_length={len(text)}")
        
        try:
            message = ChatMessage.objects.create(
                chat=chat,
                sender=request.user,
                text=text
            )
            
            # Verify it was saved
            saved_message = ChatMessage.objects.get(id=message.id)
            logger.info(f"API MESSAGE SAVED SUCCESSFULLY: message_id={saved_message.id}, chat_id={saved_message.chat_id}, created_at={saved_message.created_at}")
            
            # Count total messages for this chat
            total_messages = ChatMessage.objects.filter(chat=chat).count()
            logger.info(f"Total messages in chat {chat_id}: {total_messages}")
            
            # Send push notification to recipient
            # IMPORTANT: Only notify USER when counsellor sends (not vice versa)
            # Users are on mobile and can receive push notifications
            # Counsellors may be on web which doesn't support push notifications
            try:
                from api.utils.push_notifications import send_chat_message_notification
                # Determine recipient
                if request.user == chat.user:
                    # User sent message - don't send push notification (user already knows they sent it)
                    logger.debug(f"API: User sent message, skipping push notification (chat_id={chat_id})")
                else:
                    # Counsellor sent message, notify user
                    logger.info(
                        f"API: Counsellor sent message, sending push notification: "
                        f"chat_id={chat_id}, sender={request.user.username}, recipient={chat.user.username}"
                    )
                    send_chat_message_notification(
                        recipient=chat.user,
                        sender_name=request.user.username,
                        message_text=text,
                        chat_id=chat_id,
                        message_id=message.id  # Pass message_id for deduplication
                    )
            except Exception as e:
                logger.warning(f"API: Failed to send push notification for chat message (chat_id={chat_id}): {e}", exc_info=True)
            
        except Exception as e:
            logger.error(f"ERROR SAVING MESSAGE VIA API: chat_id={chat_id}, error={e}", exc_info=True)
            return Response(
                {"error": f"Failed to save message: {str(e)}"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

        return Response(
            ChatMessageSerializer(message).data,
            status=status.HTTP_201_CREATED
        )


class ChatTranscriptView(APIView):
    """Get read-only chat transcript with all messages."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request, chat_id: int) -> Response:
        try:
            chat = Chat.objects.select_related('user', 'counsellor').get(id=chat_id)
        except Chat.DoesNotExist:
            return Response(
                {"error": "Chat not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Check if user has access to this chat
        is_chat_user = chat.user == request.user
        is_chat_counsellor = chat.counsellor is not None and chat.counsellor == request.user
        
        if not is_chat_user and not is_chat_counsellor:
            return Response(
                {"error": "You don't have access to this chat"},
                status=status.HTTP_403_FORBIDDEN
            )
        
        # Get all messages
        messages = ChatMessage.objects.filter(
            chat=chat
        ).select_related('sender').order_by("created_at", "id")
        
        # Format transcript
        transcript = {
            "chat_id": chat.id,
            "user_name": chat.user.username,
            "counsellor_name": chat.counsellor.username if chat.counsellor else None,
            "status": chat.status,
            "started_at": chat.started_at.isoformat() if chat.started_at else None,
            "ended_at": chat.ended_at.isoformat() if chat.ended_at else None,
            "duration_minutes": chat.duration_minutes if hasattr(chat, 'duration_minutes') else None,
            "message_count": messages.count(),
            "messages": [
                {
                    "id": msg.id,
                    "sender": msg.sender.username,
                    "text": msg.text,
                    "created_at": msg.created_at.isoformat(),
                }
                for msg in messages
            ],
        }
        
        return Response(transcript, status=status.HTTP_200_OK)


class ChatFilteredListView(generics.ListAPIView):
    """List chats with filtering by status (active/completed)."""
    serializer_class = ChatSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        # Check if user is a counselor
        is_counselor = hasattr(self.request.user, 'counsellorprofile')
        
        # Get status filter from query params
        status_filter = self.request.query_params.get('status', None)
        
        if is_counselor:
            # For counselors: return chats where they are assigned
            queryset = Chat.objects.filter(counsellor=self.request.user)
        else:
            # For regular users: return only their own chats
            queryset = Chat.objects.filter(user=self.request.user)
        
        # Apply status filter
        if status_filter:
            if status_filter.lower() == 'active':
                queryset = queryset.filter(status__in=[Chat.STATUS_ACTIVE, Chat.STATUS_QUEUED])
            elif status_filter.lower() == 'completed':
                queryset = queryset.filter(status__in=[Chat.STATUS_COMPLETED, Chat.STATUS_CANCELLED])
            elif status_filter.lower() in [Chat.STATUS_ACTIVE, Chat.STATUS_QUEUED, Chat.STATUS_COMPLETED, Chat.STATUS_CANCELLED, Chat.STATUS_INACTIVE]:
                queryset = queryset.filter(status=status_filter.lower())
        
        return queryset.select_related('user', 'counsellor').order_by("-created_at", "-updated_at")
